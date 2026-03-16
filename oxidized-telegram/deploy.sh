#!/bin/bash
# Deploy Telegram Notification System
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="/opt/oxidized/data/scripts"

echo "========================================"
echo " Deploy Telegram Notification System"
echo "========================================"

# 1. Install dependencies
echo "[1/5] Installing dependencies..."
pip3 install requests --break-system-packages -q

# 2. Copy scripts
echo "[2/5] Copying scripts..."
cp "$SCRIPT_DIR/telegram_notify.py"   "$INSTALL_DIR/"
cp "$SCRIPT_DIR/oxidized_monitor.py"  "$INSTALL_DIR/"
cp "$SCRIPT_DIR/daily_summary.py"     "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/"*.py

# 3. แก้ CRLF (ถ้า edit บน Windows)
echo "[3/5] Fixing line endings..."
sed -i 's/\r//' "$INSTALL_DIR/telegram_notify.py"
sed -i 's/\r//' "$INSTALL_DIR/oxidized_monitor.py"
sed -i 's/\r//' "$INSTALL_DIR/daily_summary.py"

# 4. Setup systemd service สำหรับ monitor
echo "[4/5] Installing systemd service..."
cp "$SCRIPT_DIR/oxidized-monitor.service" /etc/systemd/system/
systemctl daemon-reload
systemctl enable oxidized-monitor
systemctl start oxidized-monitor
systemctl status oxidized-monitor --no-pager | head -10

# 5. เพิ่ม daily summary cron
echo "[5/5] Adding daily summary cron..."
CRON_FILE="/etc/cron.d/network-backup"

# เพิ่มบรรทัด daily summary (ถ้ายังไม่มี)
if ! grep -q "daily_summary" "$CRON_FILE"; then
    echo "" >> "$CRON_FILE"
    echo "# Daily summary - 08:00" >> "$CRON_FILE"
    echo "0 8 * * * root /usr/bin/python3 $INSTALL_DIR/daily_summary.py >> /opt/oxidized/data/logs/daily-summary-cron.log 2>&1" >> "$CRON_FILE"
    echo "  Added daily summary cron"
fi

echo ""
echo "========================================"
echo " Done! ขั้นตอนต่อไป:"
echo "========================================"
echo ""
echo "1. ใส่ Bot Token และ Chat ID:"
echo "   vim $INSTALL_DIR/telegram_notify.py"
echo "   แก้: YOUR_BOT_TOKEN และ YOUR_CHAT_ID"
echo ""
echo "2. ทดสอบส่ง message:"
echo "   python3 $INSTALL_DIR/telegram_notify.py"
echo ""
echo "3. ดู monitor logs:"
echo "   journalctl -u oxidized-monitor -f"
echo "   tail -f /opt/oxidized/data/logs/oxidized-monitor.log"
echo ""
echo "4. ทดสอบ daily summary:"
echo "   python3 $INSTALL_DIR/daily_summary.py"
