#!/usr/bin/env bash
set -euo pipefail
# Idempotent React app scaffolding (CRA or Vite) into authoritative WORKSPACE
WORKSPACE="/home/saqiba/Desktop/test_rle/workspace/tmp/kavia/code-generation/cricket-live-scores-dashboard-237782-237797/backend"
cd "$WORKSPACE"
# Basic env checks
if ! command -v node >/dev/null 2>&1; then echo "node not found" >&2; exit 2; fi
if ! command -v npm >/dev/null 2>&1; then echo "npm not found" >&2; exit 3; fi
# Ensure Node >= 16.0.0
NODE_VER=$(node -v | sed 's/^v//')
# compare semver simply
awk -v ver="$NODE_VER" 'BEGIN{split(ver,a,"."); if((a[1]<16)){exit 4} else {exit 0}}'
case $? in
  4) echo "Node >=16 required, found $NODE_VER" >&2; exit 4;;
esac
# If package.json exists, skip
if [ -f package.json ]; then echo "package.json exists, skipping scaffold"; exit 0; fi
# Fail if partial artifacts exist
if [ -d node_modules ] || [ -f package-lock.json ]; then echo "Partial install detected (node_modules or package-lock.json); clean workspace" >&2; exit 6; fi
# ensure only allowed files remain (idempotency guard)
shopt -s dotglob
NONTRIVIAL_COUNT=$(find . -maxdepth 1 ! -name '.' ! -name '.git' ! -name '.gitignore' ! -name '.env.development' | wc -l)
if [ "$NONTRIVIAL_COUNT" -gt 0 ]; then echo "Workspace is not empty; cannot scaffold" >&2; exit 7; fi
# Non-interactive flags
export CI=true NPM_CONFIG_UPDATE_NOTIFIER=false
# Ensure log file exists and is writable
: > "$WORKSPACE/.cra-log"
# Choose scaffold tool
if [ "${VITE:-0}" = "1" ]; then
  # Vite: use npx create-vite@latest non-interactively. Use '.' target and react template
  if command -v npm >/dev/null 2>&1; then
    # Create into current dir; npx defaults to prompting for name when not provided with '.'; explicit '.' avoids that
    if ! npx create-vite@latest . --template react > "$WORKSPACE/.cra-log" 2>&1; then cat "$WORKSPACE/.cra-log" >&2; exit 20; fi
    # npx may create package.json and leave dependencies to be installed by later step
    cat "$WORKSPACE/.cra-log"
  else
    echo "npm required for Vite scaffolding" >&2; exit 5
  fi
else
  # Prefer globally installed create-react-app binary
  if command -v create-react-app >/dev/null 2>&1; then
    # create-react-app writes files into current dir
    if ! create-react-app . --use-npm 2>&1 | tee "$WORKSPACE/.cra-log"; then cat "$WORKSPACE/.cra-log" >&2; exit 21; fi
  else
    # Fallback to npx create-react-app
    if ! npx create-react-app@latest . --use-npm 2>&1 | tee "$WORKSPACE/.cra-log"; then cat "$WORKSPACE/.cra-log" >&2; exit 22; fi
  fi
fi
# Create mock-data and copy into public/mock-data for CRA/Vite
mkdir -p "$WORKSPACE/mock-data" "$WORKSPACE/public/mock-data"
if [ ! -f "$WORKSPACE/mock-data/sample_scores.json" ]; then
  cat > "$WORKSPACE/mock-data/sample_scores.json" <<'JSON'
{"matches":[{"teamA":"A","teamB":"B","scoreA":123,"scoreB":98}]}
JSON
fi
if [ ! -f "$WORKSPACE/public/mock-data/sample_scores.json" ]; then
  cp "$WORKSPACE/mock-data/sample_scores.json" "$WORKSPACE/public/mock-data/sample_scores.json"
fi
# Add a small helper source file for fetching mock data if src exists/expected
if [ -d "$WORKSPACE/src" ] && [ ! -f "$WORKSPACE/src/mockFetch.js" ]; then
  cat > "$WORKSPACE/src/mockFetch.js" <<'JS'
export async function fetchMock(){ const r = await fetch('/mock-data/sample_scores.json'); return r.json(); }
JS
fi
# Final: confirm package.json was created
if [ ! -f package.json ]; then echo "Scaffold did not produce package.json; check $WORKSPACE/.cra-log" >&2; cat "$WORKSPACE/.cra-log" >&2; exit 23; fi
echo "Scaffold complete"
