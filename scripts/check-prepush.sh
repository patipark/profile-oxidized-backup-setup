#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT_DIR"

echo "[pre-push] Running placeholder/secret checks..."

# 1) Ensure critical placeholders still exist in tracked template/config files.
MISSING=0
while IFS='|' read -r FILE TOKEN; do
  [[ -z "$FILE" ]] && continue
  if [[ ! -f "$FILE" ]]; then
    echo "[ERROR] Missing file: $FILE"
    MISSING=1
    continue
  fi
  if ! grep -q "$TOKEN" "$FILE"; then
    echo "[ERROR] Expected placeholder '$TOKEN' not found in $FILE"
    MISSING=1
  fi
done << 'EOF'
README.md|YOUR_NMS_API_TOKEN
README.md|YOUR_GITHUB_TOKEN
README.md|YOUR_OXIDIZED_HOST
oxidized-setup/oxidized/config|YOUR_NMS_API_TOKEN
oxidized-setup/oxidized/config|YOUR_GITHUB_TOKEN
oxidized-setup/oxidized/config|YOUR_NMS_DOMAIN
oxidized-setup/setup.sh|YOUR_GITHUB_ORG
oxidized-setup/setup.sh|YOUR_GITHUB_REPO
oxidized-setup/setup.sh|YOUR_GIT_EMAIL
oxidized-setup/oxidized-stack.yml|YOUR_NMS_DOMAIN
oxidized-setup/oxidized-stack.yml|YOUR_NMS_SERVER_IP
oxidized-custom/scripts/smc_backup.py|YOUR_SWITCH_PASSWORD
oxidized-custom/scripts/er7206_backup.py|YOUR_SWITCH_PASSWORD
EOF

if [[ "$MISSING" -ne 0 ]]; then
  echo "[FAIL] Placeholder check failed. Keep repository files sanitized with YOUR_* placeholders."
  exit 1
fi

# 2) Detect high-risk secret patterns in tracked files.
SECRET_REGEX='ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|X-Auth-Token:[[:space:]]*[A-Fa-f0-9]{16,}|AKIA[0-9A-Z]{16}|BEGIN (RSA|OPENSSH|PRIVATE) KEY'
SECRET_HITS="$(git grep -nE "$SECRET_REGEX" -- . ':!.env.example' || true)"
if [[ -n "$SECRET_HITS" ]]; then
  echo "[FAIL] Potential secret(s) detected in tracked files:"
  echo "$SECRET_HITS"
  exit 1
fi

# 3) Never allow .env to be tracked.
if git ls-files --error-unmatch .env >/dev/null 2>&1; then
  echo "[FAIL] .env is tracked by git. Remove it from index before push."
  echo "       git rm --cached .env"
  exit 1
fi

echo "[pre-push] OK: no risky secrets found, placeholders still intact."
