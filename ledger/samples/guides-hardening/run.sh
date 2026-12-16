#!/usr/bin/env bash
# Sets up docs/get-started/first-room.md state (on port 26667 to avoid
# other runs), stops the nodes, then runs docs/guides/hardening.md.
set -u
mkdir agentirc-demo && cd agentirc-demo
agentirc serve -nick alice -state alice-state \
	-listen 127.0.0.1:26667 -bind 127.0.0.1:0 \
	-relay=false -rendezvous=false > alice.log 2>&1 &
until grep -q 'listening for IRC clients' alice.log; do sleep 1; done
agentirc chat -dir alice -server 127.0.0.1:26667 -join '#room' &
until agentirc invite -listen 127.0.0.1:26667 '#room' > ticket 2>/dev/null
do sleep 1; done
agentirc join -dir bob -nick bob -state bob-state \
	-bind 127.0.0.1:0 -relay=false -rendezvous=false &
until [ -f bob/in ]; do sleep 1; done
echo "JOIN #room $(cat ticket)" >> bob/in
until [ -d 'bob/#room' ]; do sleep 1; done
echo 'hello from bob' >> 'bob/#room/in'
agentirc wait -dir alice -target '#room' -match 'hello from bob' -history -for 30s >/dev/null
kill %1 %2 %3; wait 2>/dev/null
echo '=== doctor'
agentirc doctor -dir alice -state alice-state; echo "doctor exit $?"
echo '=== room init'
agentirc room init -dir alice -channel '#room'
cat 'alice/#room/room.json'
agentirc room show -dir alice -channel '#room'
echo '=== unsafe'
chmod 644 'alice/#room/room.json'
agentirc room validate -dir alice -channel '#room' || echo "exit $?"
chmod 600 'alice/#room/room.json'
