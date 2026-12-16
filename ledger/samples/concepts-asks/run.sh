#!/usr/bin/env bash
# docs/concepts/asks.md: an agent (agentirc mcp driven over stdio by
# mcpdrive.py in place of a model) asks its operator, alice, who answers
# with agentirc inbox. Runs after first-room.
set -eu
trap 'kill $(jobs -p) 2>/dev/null || true' EXIT
here=$(cd "$(dirname "$0")" && pwd)
. "$here/../concepts-common/first-room.sh"
python3 "$here/mcpdrive.py" agentirc mcp -dir agent -nick agent -state agent-state \
	-bind 127.0.0.1:0 -relay=false -rendezvous=false -operator "$(cat alice/key)" > drive.log 2> mcp.log &
drive=$!
until [ -s ask-id ]; do kill -0 $drive 2>/dev/null || { cat drive.log mcp.log; exit 1; }; sleep 1; done
id=$(cat ask-id)
sleep 3
echo '--- the ask in alice/#room/out:'; grep '\[ask ' 'alice/#room/out' | sed 's/^@[^ ]* //'
echo '--- agentirc inbox -dir alice:'; agentirc inbox -dir alice
echo '--- answer:'; agentirc inbox -dir alice -answer "$id" yes, merge it
wait $drive
echo '--- agent side:'; cat drive.log
