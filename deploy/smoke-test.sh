#!/usr/bin/env bash
# Runs an image under the pod's restrictions and checks routing and caching. Usage: smoke-test.sh <image>
set -euo pipefail
port=${PORT:-18080}
id=$(docker run -d --read-only --tmpfs /tmp --user 101:101 --cap-drop ALL \
  --security-opt no-new-privileges -p "127.0.0.1:$port:8080" "$1")
trap 'docker logs "$id" 2>&1 | tail -20; docker rm -f "$id" >/dev/null' EXIT
base="http://127.0.0.1:$port"
curl -fsS --retry 20 --retry-delay 1 --retry-all-errors -o /dev/null "$base/healthz"

check() { # path, expected status, expected Cache-Control
  local headers status cache
  headers=$(curl -sS -D - -o /dev/null "$base$1" | tr -d '\r')
  status=$(awk 'NR==1 {print $2}' <<<"$headers")
  cache=$(sed -n 's/^Cache-Control: //p' <<<"$headers")
  if [[ $status != "$2" || $cache != "$3" ]]; then
    echo "FAIL $1: got $status '$cache', want $2 '$3'"
    exit 1
  fi
  echo "ok   $1 $status '$cache'"
}

immutable='public, max-age=31536000, immutable'
check / 200 no-cache
check /charts 200 no-cache
check /projects/141-torah-mcp 200 no-cache
check /favicon.png 200 'public, max-age=604800'
check /category-art/ai.svg 200 "$immutable"
check /assets/missing.js 404 no-store
asset=$(curl -fsS "$base/" | grep -oE '/assets/[^"]+\.js' | head -1)
check "$asset" 200 "$immutable"
curl -fsS "$base/charts" | grep -q '<div id="root">'
echo "smoke test passed"
