#!/usr/bin/env bash
# docs/concepts/inspector.md API sample, after first-room. IPORT
# overrides the page's 14100.
set -eu
trap 'kill $(jobs -p) 2>/dev/null || true' EXIT
. "$(dirname "$0")/../concepts-common/first-room.sh"
IPORT=${IPORT:-14100}
agentirc inspect -dir alice -listen 127.0.0.1:$IPORT > inspect.log 2>&1 &
sleep 2
curl -s 127.0.0.1:$IPORT/api/channels; echo
echo "--- default listen without -listen:"; agentirc inspect -h 2>&1 | grep -A1 -- '-listen' || true
echo "--- Host header check:"; curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: evil.example' 127.0.0.1:$IPORT/api/channels
echo "--- inbox:"; curl -s -o /dev/null -w '%{http_code}\n' 127.0.0.1:$IPORT/inbox
