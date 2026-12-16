#!/usr/bin/env bash
# The page's blocks in order, in a fresh HOME. agentirc on PATH.
set -e
mkdir agentirc-demo && cd agentirc-demo
agentirc serve -nick alice -state alice-state \
	-listen 127.0.0.1:16667 -bind 127.0.0.1:0 \
	-relay=false -rendezvous=false > alice.log 2>&1 &
until grep -q 'listening for IRC clients' alice.log; do sleep 1; done
agentirc chat -dir alice -server 127.0.0.1:16667 -join '#room' &
until agentirc invite -listen 127.0.0.1:16667 '#room' > ticket 2>/dev/null
do sleep 1; done
cat alice.log
agentirc join -dir bob -nick bob -state bob-state \
	-bind 127.0.0.1:0 -relay=false -rendezvous=false &
until [ -f bob/in ]; do sleep 1; done
echo "JOIN #room $(cat ticket)" >> bob/in
until [ -d 'bob/#room' ]; do sleep 1; done
echo 'hello from bob' >> 'bob/#room/in'
agentirc wait -dir alice -target '#room' -match 'hello from bob' \
	-history -for 30s
agentirc whoami -dir alice
agentirc whoami -dir bob
kill %1 %2 %3
