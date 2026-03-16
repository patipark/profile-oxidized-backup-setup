#!/usr/bin/env python3
"""
Daily Backup Summary
รัน 08:00 ทุกวัน ผ่าน cron
สรุปสถานะ backup ของทุก device
"""

import sys
import requests
import logging
from pathlib import Path
from datetime import datetime, timezone

sys.path.insert(0, str(Path(__file__).parent))
from telegram_notify import notify_daily_summary

OXIDIZED_URL = "http://localhost:8888"
LOG_FILE     = "/opt/oxidized/data/logs/daily-summary.log"

# Device ทั้งหมดในระบบ
ALL_DEVICES = {
    # Oxidized devices
    "192.168.2.1":  {"name": "MikroTik",     "host": "192.168.2.1",  "type": "oxidized"},
    "192.168.2.44": {"name": "Cisco-SG350",  "host": "192.168.2.44", "type": "oxidized"},
    "192.168.2.49": {"name": "Cisco-SG300",  "host": "192.168.2.49", "type": "oxidized"},
    # Script devices
    "SMC-GS10P":    {"name": "SMC-GS10P",    "host": "192.168.2.42", "type": "script",
                     "log": "/opt/oxidized/data/logs/smc-backup.log"},
    "ER7206":       {"name": "ER7206",        "host": "192.168.1.1",  "type": "script",
                     "log": "/opt/oxidized/data/logs/er7206-backup.log"},
}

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


def check_oxidized_devices() -> list:
    results = []
    try:
        resp  = requests.get(f"{OXIDIZED_URL}/nodes.json", timeout=10)
        nodes = resp.json()
        node_map = {n["name"]: n for n in nodes}

        for key, info in ALL_DEVICES.items():
            if info["type"] != "oxidized":
                continue
            node = node_map.get(key, {})
            status  = node.get("status", "unknown")
            results.append({
                "name":    info["name"],
                "host":    info["host"],
                "status":  status,
                "changed": False,
            })
    except Exception as e:
        log.error(f"Failed to get Oxidized status: {e}")

    return results


def check_script_device(key: str, info: dict) -> dict:
    """ตรวจ log ของ SMC/ER7206 ว่า backup สำเร็จวันนี้ไหม"""
    log_file = Path(info["log"])
    today    = datetime.now().strftime("%Y-%m-%d")

    result = {
        "name":    info["name"],
        "host":    info["host"],
        "status":  "unknown",
        "changed": False,
    }

    if not log_file.exists():
        result["status"] = "no_log"
        return result

    lines = log_file.read_text().splitlines()
    # หา log ของวันนี้
    today_lines = [l for l in lines if today in l]

    if not today_lines:
        result["status"] = "no_backup_today"
        return result

    # เช็คว่า success หรือ fail
    success = any("SUCCESS" in l for l in today_lines)
    failed  = any("FAILED" in l for l in today_lines)

    result["status"] = "success" if success else ("failed" if failed else "unknown")
    return result


def main():
    today = datetime.now().strftime("%Y-%m-%d")
    log.info(f"Running daily summary for {today}")

    results = check_oxidized_devices()

    # เพิ่ม script devices
    for key, info in ALL_DEVICES.items():
        if info["type"] == "script":
            results.append(check_script_device(key, info))

    # Log summary
    for r in results:
        log.info(f"  {r['name']}: {r['status']}")

    # Send Telegram
    notify_daily_summary(results)
    log.info("Daily summary sent")


if __name__ == "__main__":
    main()
