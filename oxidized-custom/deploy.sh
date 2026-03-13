#!/bin/bash
# ============================================================
# Deploy Custom Models + SMC Backup Setup
# รันด้วย: sudo bash deploy.sh
# ============================================================

set -e

OXIDIZED_DATA="/opt/oxidized/data"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "============================================"
echo " Deploy Custom Models + SMC Backup"
echo "============================================"

# ─────────────────────────────────
# 1. Copy ER7206 model → Oxidized
# ─────────────────────────────────
echo "[1/4] Installing ER7206 Oxidized model..."
mkdir -p "$OXIDIZED_DATA/model"
cp "$SCRIPT_DIR/model/tplink_er.rb" "$OXIDIZED_DATA/model/"
chown 30000:30000 "$OXIDIZED_DATA/model/tplink_er.rb"
echo "  Done: $OXIDIZED_DATA/model/tplink_er.rb"

# ─────────────────────────────────
# 2. Install Python deps สำหรับ SMC backup
# ─────────────────────────────────
echo "[2/4] Installing Python dependencies..."
pip3 install paramiko --break-system-packages -q
echo "  Done"

# ─────────────────────────────────
# 3. Copy SMC backup script
# ─────────────────────────────────
echo "[3/4] Installing SMC backup script..."
mkdir -p "$OXIDIZED_DATA/scripts"
cp "$SCRIPT_DIR/scripts/smc_backup.py" "$OXIDIZED_DATA/scripts/"
chmod +x "$OXIDIZED_DATA/scripts/smc_backup.py"

# ใส่ password จริง
echo ""
echo "  ⚠️  แก้ password ใน script:"
echo "  sudo nano $OXIDIZED_DATA/scripts/smc_backup.py"
echo "  หาบรรทัด: password: 'YOUR_SWITCH_PASSWORD'"
echo ""

# ─────────────────────────────────
# 4. Update Oxidized config (เพิ่ม ER7206)
# ─────────────────────────────────
echo "[4/4] Reminder: Update /opt/oxidized/data/config"
echo ""
echo "  เพิ่ม model_map:"
echo "    tplink_er: tplink_er"
echo ""
echo "  เพิ่ม SSH legacy options:"
echo "    input:"
echo "      ssh:"
echo "        secure: false"
echo "        port: 22"
echo "        auth_methods: [password]"
echo "        append_all_supported_algorithms: true"
echo ""
echo "  เพิ่ม per-device vars สำหรับ ER7206 ใน LibreNMS:"
echo "  → LibreNMS device YOUR_ER7206_IP → Edit → Misc"
echo "  → Override OS: tplink_er"
echo ""

# Setup cron สำหรับ SMC backup (02:30 ทุกวัน)
echo "Setting up cron for SMC backup..."
CRON_LINE="30 2 * * * root /usr/bin/python3 $OXIDIZED_DATA/scripts/smc_backup.py >> $OXIDIZED_DATA/logs/smc-cron.log 2>&1"
echo "$CRON_LINE" > /etc/cron.d/smc-backup
chmod 644 /etc/cron.d/smc-backup
echo "  Cron: daily at 02:30"

echo ""
echo "============================================"
echo " Done! ขั้นตอนต่อไป:"
echo "============================================"
echo ""
echo "1. แก้ password:"
echo "   sudo nano $OXIDIZED_DATA/scripts/smc_backup.py"
echo ""
echo "2. ทดสอบ SMC backup:"
echo "   sudo python3 $OXIDIZED_DATA/scripts/smc_backup.py"
echo ""
echo "3. Update Oxidized config แล้ว restart:"
echo "   sudo nano $OXIDIZED_DATA/config"
echo "   docker service update --force oxidized_oxidized"
echo ""
echo "4. Exclude ER7206 ออกจาก LibreNMS oxidized list"
echo "   หรือเปลี่ยน OS mapping ใน LibreNMS ให้ตรงกับ model"
