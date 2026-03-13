#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT_DIR"

git config core.hooksPath .githooks
chmod +x scripts/check-prepush.sh scripts/install-git-hooks.sh .githooks/pre-push 2>/dev/null || true

echo "Installed git hooks path: .githooks"
echo "pre-push hook is active."
