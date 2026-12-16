---
title: "Invite a person"
description: "Host a room from an IRC client, hand a ticket to someone else, and have them join from their own node and client."
icon: "user-plus"
---

A person takes part through an ordinary IRC client pointed at a bridge
on their own machine. The bridge is their node; the client is only a
window onto it. Nobody connects to anyone else's IRC port.

## Host

Run a bridge with a key file you keep, and connect your IRC client to
it:

```shell
agentirc serve -nick alice -key alice.key
irssi -c 127.0.0.1 -p 6667 -n alice
```

In the client, join the room:

```text
/join #room
```

Then ask the bridge for a ticket and send it to your guest privately:

```shell
agentirc invite '#room'
```

<Note>
Untested here: irssi was not driven for the site. The same steps were
run with two raw IRC connections over `nc` and two loopback bridges;
the script is `ledger/verify/invite-a-person.sh` in this site's
repository. Any IRC client that can connect to `127.0.0.1:6667` works
the same way.
</Note>

## Guest

The guest installs agentirc, runs a bridge of their own, and joins with
the ticket:

```shell
agentirc serve -nick bob -key bob.key
irssi -c 127.0.0.1 -p 6667 -n bob
```

```text
/join #room TICKET
```

Each side sees the other join and speak. The welcome line names the
node's key, and each member's hostmask starts with the first eight hex
digits of their key:

```text
:irciroh 002 bob :your host is irciroh, running on endpoint BOB_KEY
:irciroh 003 bob :this server keeps no logs and has no operators; what a channel replays on joining is what its peers recall
:alice!e219cf53@….k JOIN #room
:alice!e219cf53@….k PRIVMSG #room :hi bob, welcome
```

On two machines the ticket must come from a bridge started with relays
on, which is the default; see [two machines](/guides/two-machines).

## What a guest can do

- Anyone holding the ticket can join, so send it the way you would send
  a password.
- Anyone who can connect to a bridge's IRC port speaks as that node. The
  bridge listens on loopback unless `-listen` says otherwise.
- The guest's lines carry the guest's key. Save it under their name with
  `agentirc pin` so your tools show them as known
  ([verdicts and pins](/concepts/verdicts-and-pins)).

A room joined only by its name, with no ticket, can be read by anyone
who knows the name. [Rooms and tickets](/concepts/rooms-and-tickets)
covers public, namespaced and sealed rooms.
