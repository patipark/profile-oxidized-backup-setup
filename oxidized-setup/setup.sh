#!/bin/bash
# ============================================================
# Oxidized Docker Setup Script
# รันด้วย: sudo bash setup.sh
# ============================================================

set -e

OXIDIZED_DATA="/opt/oxidized/data"
GITHUB_REPO="https://github.com/YOUR_GITHUB_ORG/YOUR_GITHUB_REPO"
GITHUB_TOKEN=""   # ← ใส่ token ใหม่ที่นี่
GIT_USER="YOUR_SWITCH_USERNAME"
GIT_EMAIL="YOUR_GIT_EMAIL"

echo "============================================"
echo " Oxidized Docker Setup - Pro-File Company"
echo "============================================"

# ─────────────────────────────────
# 1. Create directories
# ─────────────────────────────────
echo "[1/7] Creating directories..."
mkdir -p "$OXIDIZED_DATA"
mkdir -p "$OXIDIZED_DATA/configs.git"

# ─────────────────────────────────
# 2. Copy config files
# ─────────────────────────────────
echo "[2/7] Copying config files..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cp "$SCRIPT_DIR/oxidized/config" "$OXIDIZED_DATA/config"

# ─────────────────────────────────
# 3. Init local git repo
# ─────────────────────────────────
echo "[3/7] Initializing local git repo..."
cd "$OXIDIZED_DATA/configs.git"

if [ ! -d ".git" ]; then
  git init
  git config user.name "$GIT_USER"
  git config user.email "$GIT_EMAIL"

  # Set remote GitHub (with token embedded for push)
  GITHUB_URL_WITH_TOKEN="https://${GIT_USER}:${GITHUB_TOKEN}@github.com/YOUR_GITHUB_ORG/YOUR_GITHUB_REPO.git"
  git remote add origin "$GITHUB_URL_WITH_TOKEN"

  # Initial commit
  echo "# Profile Network Configs" > README.md
  echo "Network device configuration backups - managed by Oxidized" >> README.md
  echo "" >> README.md
  echo "⚠️ This repository contains network configs - keep PRIVATE" >> README.md
  git add README.md
  git commit -m "Initial commit"

  echo "  Git repo initialized"
else
  echo "  Git repo already exists, skipping init"
fi

cd /

# ─────────────────────────────────
# 4. Permissions
# ─────────────────────────────────
echo "[4/7] Setting permissions..."
# Oxidized runs as UID 30000 inside container
chown -R 30000:30000 "$OXIDIZED_DATA" 2>/dev/null || \
  chmod -R 755 "$OXIDIZED_DATA"

# ─────────────────────────────────
# 5. Stop native Oxidized (ถ้ายังรันอยู่)
# ─────────────────────────────────
echo "[5/7] Stopping native Oxidized if running..."
pkill -f oxidized || echo "  (not running, skip)"
systemctl stop oxidized 2>/dev/null || true
systemctl disable oxidized 2>/dev/null || true

# ─────────────────────────────────
# 6. Deploy Docker stack
# ─────────────────────────────────
echo "[6/7] Deploying Docker stack..."
cd "$SCRIPT_DIR"
docker stack deploy -c oxidized-stack.yml oxidized

echo "  Waiting for container to start..."
sleep 10

# Check
docker service ls | grep oxidized

# ─────────────────────────────────
# 7. Push initial commit to GitHub
# ─────────────────────────────────
echo "[7/7] Pushing to GitHub..."
cd "$OXIDIZED_DATA/configs.git"
git push -u origin main 2>/dev/null || git push -u origin master 2>/dev/null || echo "  (push failed - check token)"

echo ""
echo "============================================"
echo " Setup Complete!"
echo "============================================"
echo ""
echo "🌐 Oxidized Web UI : http://YOUR_OXIDIZED_HOST:8888"
echo "📁 Backup data     : $OXIDIZED_DATA"
echo "📦 GitHub repo     : $GITHUB_REPO"
echo ""
echo "📋 ขั้นตอนต่อไป:"
echo "  1. ตรวจสอบ Web UI ที่ http://YOUR_OXIDIZED_HOST:8888"
echo "  2. ใส่ Telegram token ใน: $OXIDIZED_DATA/config"
echo "  3. เพิ่ม Oxidized URL ใน LibreNMS:"
echo "     LibreNMS → Settings → External Integration → Oxidized"
echo "     URL: http://YOUR_OXIDIZED_HOST:8888"
echo ""
echo "📊 ดู logs:"
echo "  docker service logs -f oxidized_oxidized"
