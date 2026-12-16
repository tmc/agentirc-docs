#!/usr/bin/env bash
# docs/guides/parser-race.md "Open the recorded race", with a fixed port
# and the view's JSON API in place of a browser. Run from the checkout
# root with agentirc built from it on PATH, so that $! is the listener.
set -u
REC=$(mktemp -d)/recorded
cp -R examples/parser-race/recorded "$REC"
chmod -R go-rwx "$REC"
agentirc inspect -dir "$REC" -listen 127.0.0.1:28111 > inspect.log 2>&1 &
pid=$!
until curl -fs http://127.0.0.1:28111/api/views >/dev/null 2>&1; do sleep 1; done
echo '=== /api/views'; curl -s http://127.0.0.1:28111/api/views; echo
echo '=== /api/views/hillclimb-demo'; curl -s http://127.0.0.1:28111/api/views/hillclimb-demo | head -c 3000; echo
kill $pid; wait $pid 2>/dev/null
echo '=== checkout directory, unchanged permissions'
agentirc inspect -dir examples/parser-race/recorded -listen 127.0.0.1:28112 2>&1 &
pid=$!; sleep 15; curl -s http://127.0.0.1:28112/api/channels; echo; kill $pid; wait $pid 2>/dev/null
