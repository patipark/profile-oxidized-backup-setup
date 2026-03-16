#!/usr/bin/env python3
"""
Oxidized Monitor
- poll Oxidized API ทุก 5 นาที
- แจ้ง Telegram เมื่อ config เปลี่ยน หรือ device fail
- รันเป็น service ตลอดเวลา
"""

import sys
import time
import json
import logging
import requests
from pathlib import Path
from datetime import datetime

# Import telegram helper
sys.path.insert(0, str(Path(__file__).parent))
from telegram_notify import notify_backup_failed, notify_config_changed

# ─────────────────────────────────────────────
OXIDIZED_URL   = "http://localhost:8888"
POLL_INTERVAL  = 300   # 5 นาที
LOG_FILE       = "/opt/oxidized/data/logs/oxidized-monitor.log"
STATE_FILE     = "/opt/oxidized/data/logs/oxidized-monitor-state.json"

# Device ที่ Oxidized จัดการ (ไม่รวม SMC/ER7206 ที่ใช้ script แยก)
OXIDIZED_DEVICES = {
    "192.168.2.1":  "MikroTik",
    "192.168.2.44": "Cisco-SG350",
    "192.168.2.49": "Cisco-SG300",
}
# ─────────────────────────────────────────────

Path(LOG_FILE).parent.mkdir(parents=True, exist_ok=True)
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    handlers=[
        logging.FileHandler(LOG_FILE),
        logging.StreamHandler(sys.stdout),
    ]
)
log = logging.getLogger(__name__)


def load_state() -> dict:
    try:
        return json.loads(Path(STATE_FILE).read_text())
    except Exception:
        return {}


def save_state(state: dict):
    Path(STATE_FILE).write_text(json.dumps(state, indent=2))


def get_nodes() -> list:
    try:
        resp = requests.get(f"{OXIDIZED_URL}/nodes.json", timeout=10)
        resp.raise_for_status()
        return resp.json()
    except Exception as e:
        log.error(f"Failed to get nodes: {e}")
        return []


def check_nodes(state: dict) -> dict:
    nodes = get_nodes()
    if not nodes:
        return state

    new_state = dict(state)

    for node in nodes:
        name   = node.get("name", "")
        host   = node.get("ip", name)
        status = node.get("status", "")
        mtime  = node.get("time", "")

        # ข้าม device ที่ไม่อยู่ใน list
        if name not in OXIDIZED_DEVICES:
            continue

        display_name = OXIDIZED_DEVICES.get(name, name)
        prev         = state.get(name, {})

        # ─── Check: backup failed ───
        if status == "no_connection":
            # แจ้งเฉพาะครั้งแรกที่ fail (ไม่แจ้งซ้ำทุก poll)
            if prev.get("status") != "no_connection":
                log.warning(f"Device failed: {display_name} ({host})")
                last = node.get("last", {}) or {}
                err  = last.get("status", "no_connection")
                notify_backup_failed(display_name, host, err)

        # ─── Check: config changed ───
        if status == "success" and mtime and mtime != "unknown":
            prev_mtime = prev.get("mtime", "")
            if prev_mtime and mtime != prev_mtime:
                log.info(f"Config changed: {display_name} ({host})")
                notify_config_changed(display_name, host)

        new_state[name] = {
            "status": status,
            "mtime":  mtime,
            "host":   host,
        }

    return new_state


def main():
    log.info("Oxidized Monitor started")
    state = load_state()

    while True:
        try:
            state = check_nodes(state)
            save_state(state)
        except Exception as e:
            log.error(f"Monitor error: {e}")

        time.sleep(POLL_INTERVAL)


if __name__ == "__main__":
    main()
