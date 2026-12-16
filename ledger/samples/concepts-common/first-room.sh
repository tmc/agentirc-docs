# Sourced by the concept-page run.sh scripts: the steps of
# docs/get-started/first-room.md up to "Send a line", leaving alice's
# bridge and chat and bob's join running in the background. PORT
# overrides the page's IRC port 16667 so runs can share a host.
PORT=${PORT:-16667}
mkdir agentirc-demo && cd agentirc-demo
agentirc serve -nick alice -state alice-state \
	-listen 127.0.0.1:$PORT -bind 127.0.0.1:0 \
	-relay=false -rendezvous=false > alice.log 2>&1 &
until grep -q 'listening for IRC clients' alice.log; do sleep 1; done
agentirc chat -dir alice -server 127.0.0.1:$PORT -join '#room' > chat.log 2>&1 &
until agentirc invite -listen 127.0.0.1:$PORT '#room' > ticket 2>/dev/null
do sleep 1; done
agentirc join -dir bob -nick bob -state bob-state \
	-bind 127.0.0.1:0 -relay=false -rendezvous=false > join.log 2>&1 &
until [ -f bob/in ]; do sleep 1; done
echo "JOIN #room $(cat ticket)" >> bob/in
until [ -d 'bob/#room' ]; do sleep 1; done
echo 'hello from bob' >> 'bob/#room/in'
agentirc wait -dir alice -target '#room' -match 'hello from bob' \
	-history -for 30s
