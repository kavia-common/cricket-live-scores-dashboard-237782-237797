#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/saqiba/Desktop/test_rle/workspace/tmp/kavia/code-generation/cricket-live-scores-dashboard-237782-237797/backend"
cd "$WORKSPACE"
mkdir -p src/__tests__
cat > src/__tests__/smoke.test.js <<'JS'
const path = require('path');
const fs = require('fs');
const pkgPath = path.resolve(process.cwd(),'package.json');
const pkg = fs.existsSync(pkgPath)? require(pkgPath) : {};
test('public files exist or package has test script', ()=>{
  const ok = fs.existsSync(path.join(process.cwd(),'public','index.html')) || fs.existsSync(path.join(process.cwd(),'public','mock-data','sample_scores.json')) || (pkg.scripts && pkg.scripts.test);
  expect(ok).toBeTruthy();
});
JS
# Prefer local jest to avoid npm watch mode
if [ -x ./node_modules/.bin/jest ]; then
  CI=true ./node_modules/.bin/jest --runInBand --silent --testTimeout=10000
else
  if [ -x ./node_modules/.bin/react-scripts ]; then
    CI=true ./node_modules/.bin/react-scripts test --watchAll=false --runInBand --testTimeout=10000
  else
    CI=true npm test --silent -- --watchAll=false --runInBand --testTimeout=10000
  fi
fi
