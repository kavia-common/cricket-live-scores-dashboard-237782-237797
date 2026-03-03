#!/usr/bin/env bash
set -euo pipefail
# dependencies install step (non-interactive)
WORKSPACE="/home/saqiba/Desktop/test_rle/workspace/tmp/kavia/code-generation/cricket-live-scores-dashboard-237782-237797/backend"
cd "$WORKSPACE"
[ -f package.json ] || { echo "package.json missing; cannot install" >&2; exit 8; }
# detect project type using node (no jq)
PROJECT_TYPE=$(node -e "const p=require('./package.json'); console.log((p.devDependencies&&p.devDependencies.vite)||(p.dependencies&&p.dependencies.vite)||'cra')")
if [ "$PROJECT_TYPE" = "cra" ]; then PROJECT_TYPE="cra"; else PROJECT_TYPE="vite"; fi
LOG=/tmp/npm-install.log
# Ensure npm available
command -v npm >/dev/null 2>&1 || { echo "npm not found" >&2; exit 6; }
# Use npm ci when package-lock.json exists
if [ -f package-lock.json ]; then
  npm ci --no-audit --no-fund --progress=false >"$LOG" 2>&1 || { echo "npm ci failed - showing tail of log:" >&2; tail -n 200 "$LOG" >&2; exit 9; }
else
  npm i --no-audit --no-fund --progress=false >"$LOG" 2>&1 || { echo "npm install failed - showing tail of log:" >&2; tail -n 200 "$LOG" >&2; exit 10; }
fi
# Validate Node and npm presence and print versions (runtime, read from binaries)
node -v >/dev/null 2>&1 || { echo "node not found after install" >&2; exit 7; }
# Print actual runtime versions
node -v || true
npm -v || true
# Validate project-specific packages by reading package files (avoid relying on CLI --version)
if [ "$PROJECT_TYPE" = "cra" ]; then
  if [ -f node_modules/react-scripts/package.json ]; then
    node -e "console.log('react-scripts', require('./node_modules/react-scripts/package.json').version)" || true
  else
    echo "react-scripts not found in node_modules" >&2
    echo "Tail of npm log:" >&2; tail -n 200 "$LOG" >&2
    exit 11
  fi
  # Print declared react version from root package.json if present
  node -e "const p=require('./package.json'); console.log('declared react ->', (p.dependencies&&p.dependencies.react)||p.devDependencies&&p.devDependencies.react||'not-declared')" || true
else
  if [ -f node_modules/vite/package.json ]; then
    node -e "console.log('vite', require('./node_modules/vite/package.json').version)" || true
  else
    echo "vite not found in node_modules" >&2
    echo "Tail of npm log:" >&2; tail -n 200 "$LOG" >&2
    exit 12
  fi
  # Optionally show declared frameworks
  node -e "const p=require('./package.json'); console.log('declared deps ->', JSON.stringify(p.dependencies||{}, null, 2).slice(0,1000))" || true
fi
# Final success
exit 0
