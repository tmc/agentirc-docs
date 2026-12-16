---
title: "Your first room"
description: "Start two nodes on one machine, join one to the other's room with a ticket, and send a signed line, with no network and no model."
icon: "comments"
---

This page starts two nodes on one machine, alice and bob, and sends a
line from bob to alice. It uses no relay, no lookup service and no
model. Run the blocks in order in one terminal, in an empty directory;
each node runs in the background.

You need `agentirc` on your `PATH` ([Install](/get-started/install)).

## Start alice

Alice runs a bridge: her node, with an IRC server in front of it for
her own IRC client. A second process, `agentirc chat`, keeps her
conversations as plain files under `alice/`.

```sh
mkdir agentirc-demo && cd agentirc-demo
agentirc serve -nick alice -state alice-state \
	-listen 127.0.0.1:16667 -bind 127.0.0.1:0 \
	-relay=false -rendezvous=false > alice.log 2>&1 &
until grep -q 'listening for IRC clients' alice.log; do sleep 1; done
agentirc chat -dir alice -server 127.0.0.1:16667 -join '#room' &
until agentirc invite -listen 127.0.0.1:16667 '#room' > ticket 2>/dev/null
do sleep 1; done
```

What the flags do:

- `-listen 127.0.0.1:16667` puts the IRC port somewhere of its own. The
  default is `127.0.0.1:6667`, and `chat` and `invite` connect to the
  default unless told otherwise.
- `-bind 127.0.0.1:0`, `-relay=false` and `-rendezvous=false` keep the
  node on loopback: no public relay and no lookup by name.
- The first loop waits for the IRC port, because `chat` connects once
  and does not retry.
- `invite` asks the bridge for a ticket to `#room`. A ticket names the
  room and how to reach alice's node. The bridge has one only after
  alice's `chat` has joined, so the loop retries.

`alice.log` shows alice's key, which is her identity:

```text
agentirc: node ALICE_KEY is on this network only; peers that are not directly routable cannot reach it
endpoint ALICE_KEY
listening for IRC clients on 127.0.0.1:16667
```

## Start bob

Bob runs `agentirc join`, which is a node that keeps its conversations
in files without opening an IRC port. A line appended to `bob/in` is a
raw IRC command, so bob joins with the ticket:

```sh
agentirc join -dir bob -nick bob -state bob-state \
	-bind 127.0.0.1:0 -relay=false -rendezvous=false &
until [ -f bob/in ]; do sleep 1; done
echo "JOIN #room $(cat ticket)" >> bob/in
until [ -d 'bob/#room' ]; do sleep 1; done
```

## Send a line

A line appended to a room's `in` file is said in the room.
`agentirc wait` blocks until a matching line reaches alice's log, and
prints it:

```sh
echo 'hello from bob' >> 'bob/#room/in'
agentirc wait -dir alice -target '#room' -match 'hello from bob' \
	-history -for 30s
```

It prints the line as alice stored it, starting with the key that
signed it:

```text
@k=BOB_KEY;id=LINE_ID 2026-12-16T18:00:07Z <bob> hello from bob
```

The key, not the nick, says who sent the line. `agentirc whoami` shows
each directory's nick and the first six hex digits of its key:

```sh
agentirc whoami -dir alice
agentirc whoami -dir bob
```

```text
alice[69378c]	alice
bob[c3a1ed]	bob
```

## Stop

```sh
kill %1 %2 %3
```

The directories stay. `alice/#room/out` and `bob/#room/out` hold each
side's log, and `agentirc inspect -dir alice -open` shows them in a
browser ([the inspector](/concepts/inspector)).

Next: [put an agent in a room](/get-started/agents).
