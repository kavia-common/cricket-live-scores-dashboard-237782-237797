#!/usr/bin/env bash
set -euo pipefail

WORKSPACE="/home/saqiba/Desktop/test_rle/workspace/tmp/kavia/code-generation/cricket-live-scores-dashboard-237782-237797/backend"
cd "$WORKSPACE"
# ensure env file exists and export critical env for immediate shell
[ -f .env.development ] || printf "NODE_ENV=development\nBROWSER=none\nHOST=0.0.0.0\nPORT=3000\n" > .env.development
export NODE_ENV=development
export BROWSER=none
export HOST=0.0.0.0
export PORT=${PORT:-3000}

# Start the headless dev server in foreground. Prefer CRA, fallback to dev script (Vite)
if [ -x ./node_modules/.bin/react-scripts ]; then
  exec npm start
else
  if [ -f package.json ] && grep -q '"dev"' package.json; then
    exec npm run dev
  else
    echo "No known dev start command found (react-scripts or dev script)." >&2
    exit 13
  fi
fi
