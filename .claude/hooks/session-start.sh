#!/bin/bash
# BGA Game Development — Session Start Hook
# Installs JS and PHP tooling so linters are available from the first message.
set -euo pipefail

# Only run full install in remote (web) environments
if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
    exit 0
fi

echo "==> [session-start] Installing JS dependencies..."
cd "$CLAUDE_PROJECT_DIR"
npm install --prefer-offline --no-audit --no-fund 2>&1

echo "==> [session-start] Installing PHP (Composer) dependencies..."
composer install --no-interaction --prefer-dist --no-progress 2>&1

echo "==> [session-start] Done."
