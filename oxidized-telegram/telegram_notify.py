#!/usr/bin/env python3
"""
Telegram Notification Helper
ใช้ร่วมกับทุก script
"""

import requests
import logging

TELEGRAM_BOT_TOKEN = "YOUR_BOT_TOKEN"    # ← แก้ตรงนี้
TELEGRAM_CHAT_ID   = "YOUR_CHAT_ID"      # ← แก้ตรงนี้

log = logging.getLogger(__name__)

def send_telegram(message: str, silent: bool = False) -> bool:
    """ส่ง message ไป Telegram"""
    try:
        url  = f"https://api.telegram.org/bot{TELEGRAM_BOT_TOKEN}/sendMessage"
        resp = requests.post(url, json={
            "chat_id":              TELEGRAM_CHAT_ID,
            "text":                 message,
            "parse_mode":           "HTML",
            "disable_notification": silent,
        }, timeout=10)
        resp.raise_for_status()
        return True
    except Exception as e:
        log.error(f"Telegram send failed: {e}")
        return False


def notify_backup_failed(device_name: str, host: str, error: str):
    send_telegram(
        f"🔴 <b>Backup Failed</b>\n"
        f"📍 Device: <b>{device_name}</b>\n"
        f"🌐 IP: {host}\n"
        f"❌ Error: {error}"
    )


def notify_config_changed(device_name: str, host: str):
    send_telegram(
        f"⚠️ <b>Config Changed</b>\n"
        f"📍 Device: <b>{device_name}</b>\n"
        f"🌐 IP: {host}\n"
        f"🔗 <a href='http://192.168.2.254:8888/node/show/{device_name}'>View in Oxidized</a>"
    )


def notify_daily_summary(results: list):
    success = [r for r in results if r["status"] == "success"]
    failed  = [r for r in results if r["status"] != "success"]
    changed = [r for r in results if r.get("changed")]

    lines = ["📊 <b>Network Backup Daily Summary</b>\n"]

    # รายการ device ทุกตัว
    for i, r in enumerate(results, 1):
        if r["status"] == "success":
            icon = "✅"
        elif r["status"] == "no_backup_today":
            icon = "⏭️"
        else:
            icon = "❌"
        lines.append(f"{i}. {r['name']} ({r['host']}) : {icon} {r['status']}")

    if changed:
        lines.append(f"\n⚠️ Config Changed ({len(changed)}):")
        for r in changed:
            lines.append(f"  • {r['name']} ({r['host']})")

    lines.append(f"\n✅ Success: {len(success)}/{len(results)} devices")

    send_telegram("\n".join(lines))

if __name__ == "__main__":
    print("Testing Telegram notification...")
    ok = send_telegram(
        "✅ <b>Network Backup System</b>\n"
        "Telegram notification ทำงานแล้ว!\n"
        f"🕐 Test time: {__import__('datetime').datetime.now().strftime('%Y-%m-%d %H:%M:%S')}"
    )
    print("Success!" if ok else "Failed!")
