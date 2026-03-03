#!/usr/bin/env bash
set -euo pipefail
# validation: build app, start minimal static server on 0.0.0.0, verify HTTP 200, show snippet, terminate cleanly
WORKSPACE="/home/saqiba/Desktop/test_rle/workspace/tmp/kavia/code-generation/cricket-live-scores-dashboard-237782-237797/backend"
cd "$WORKSPACE"
[ -f package.json ] || { echo "package.json missing; cannot validate" >&2; exit 14; }
# Build (capture log)
/tmp/npm-build.log
npm run build --silent > /tmp/npm-build.log 2>&1 || { echo "Build failed; tail of build log:" >&2; tail -n 200 /tmp/npm-build.log >&2; exit 15; }
PORT=${PORT:-3000}
# Create minimal Node static server that binds explicitly to 0.0.0.0
TMP_SERVER_JS=/tmp/simple_static_server.js
cat > "$TMP_SERVER_JS" <<'JS'
const http = require('http'), fs = require('fs'), path = require('path');
const port = process.env.PORT || 3000; const host = '0.0.0.0';
const base = path.resolve(process.cwd(), 'build');
const mime = { '.html': 'text/html', '.js': 'application/javascript', '.css': 'text/css', '.json':'application/json', '.png':'image/png', '.jpg':'image/jpeg', '.svg':'image/svg+xml' };
const server = http.createServer((req, res) => {
  try {
    let urlPath = decodeURIComponent(req.url.split('?')[0]);
    if (urlPath === '/' || urlPath === '') urlPath = '/index.html';
    let p = path.join(base, urlPath);
    if (!p.startsWith(base)) { res.writeHead(403); res.end('Forbidden'); return; }
    fs.stat(p, (e, s) => {
      if (e || !s.isFile()) { res.writeHead(404); res.end('Not found'); return; }
      const ext = path.extname(p);
      if (mime[ext]) res.setHeader('Content-Type', mime[ext]);
      fs.createReadStream(p).pipe(res);
    });
  } catch (err) { res.writeHead(500); res.end('Server error'); }
});
server.listen(port, host, () => { console.log('READY:' + host + ':' + port); });
JS
# Ensure server script is readable
chmod 644 "$TMP_SERVER_JS"
# Start server with nohup and capture PID reliably
nohup node "$TMP_SERVER_JS" > /tmp/validation_server.log 2>&1 &
SERVER_PID=$!
# Poll log for READY marker (10s)
READY=0
for i in {1..10}; do
  sleep 1
  if grep -q '^READY:' /tmp/validation_server.log 2>/dev/null; then READY=1; break; fi
  # Also check process still alive
  kill -0 "$SERVER_PID" 2>/dev/null || { break; }
done
if [ "$READY" -ne 1 ]; then
  echo "Server did not report READY within timeout; server log (tail):" >&2
  tail -n 200 /tmp/validation_server.log >&2 || true
  kill "$SERVER_PID" 2>/dev/null || true
  exit 16
fi
# Validate HTTP 200 on localhost and 127.0.0.1 (try both)
OK=0
for ADDR in 127.0.0.1 localhost; do
  HTTP_STATUS=$(curl -s -o /tmp/validation_response.html -w "%{http_code}" "http://$ADDR:$PORT/" || true)
  if [ "$HTTP_STATUS" = "200" ]; then OK=1; break; fi
done
if [ "$OK" -ne 1 ]; then
  echo "HTTP validation failed; server log (tail):" >&2
  tail -n 200 /tmp/validation_server.log >&2 || true
  kill "$SERVER_PID" 2>/dev/null || true
  exit 17
fi
# Output success and snippet
echo "HTTP_STATUS=200"
head -n 20 /tmp/validation_response.html || true
# Clean shutdown
kill "$SERVER_PID" 2>/dev/null || true
# wait for termination up to 5s
for i in {1..5}; do
  sleep 1
  kill -0 "$SERVER_PID" 2>/dev/null || { SERVER_PID=0; break; }
done
if [ "${SERVER_PID:-0}" != "0" ]; then echo "Failed to terminate server $SERVER_PID" >&2; exit 18; fi
