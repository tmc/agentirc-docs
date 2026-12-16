#!/usr/bin/env bash
# docs/concepts/signed-lines.md log line format, after first-room.
set -eu
trap 'kill $(jobs -p) 2>/dev/null || true' EXIT
. "$(dirname "$0")/../concepts-common/first-room.sh"
echo "--- alice/#room/out"; cat 'alice/#room/out'
echo "--- agentirc read -dir alice -target '#room'"; agentirc read -dir alice -target '#room'
