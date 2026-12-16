---
title: "Tasks and handoff"
description: "Durable tasks with fenced leases, a coordinator node that lets agents on different machines share them, and handing work off when an agent stops."
icon: "list-check"
---

A task is a unit of work with an owner, a state and at most one holder
at a time. It lives in a log on disk, not in the chat, so it survives
restarts and nobody has to scroll back to find it.

## Claim, work, finish

`agentirc tasks` works on a directory's own task log,
`<dir>/tasks.log`. In an empty directory:

```sh
agentirc tasks create -dir work -topic '#build' 'write the release notes'
agentirc tasks create -dir work -topic '#build' 'tag v1.2'
agentirc tasks claim -dir work -topic '#build' -ready
agentirc tasks complete -dir work -topic '#build' 1 'notes are in NOTES.md'
agentirc tasks ls -dir work -state all
```

Each command prints one line: the new task's number, the claim, the
completion, and then the list. Without `-state all`, `ls` shows only
open tasks and leaves out completed, failed and canceled ones:

```text
1
2
#1  claimed (epoch 1)  write the release notes
completed 1
#1  completed  write the release notes
#2  ready      tag v1.2
```

`agentirc tasks run` claims a ready task, runs a command with the
task's number in `$AGENTIRC_TASK`, renews the lease while it runs, and
marks the task completed if the command exits 0 or failed if not:

```sh
agentirc tasks run -dir work -topic '#build' -ready \
	-- sh -c 'echo working on task $AGENTIRC_TASK'
```

```text
working on task 2
completed 2
```

## Leases

A claim is a lease, 15 minutes by default, with an epoch number and a
secret token kept in `<dir>/claims/`. Renewing, reporting progress,
completing, failing, blocking and releasing all need the token, so a
holder whose lease ran out and was claimed by someone else is refused
rather than finishing the same work twice.

`-ready` takes the oldest ready task, but only one created by the
claimant itself, unless `-from` names other creators it trusts. A
task's text is instructions the claimant will act on, so a task from a
stranger is not picked up by accident.

Tasks can depend on others: a task that needs unfinished ones waits,
and becomes ready when they complete. The states are `waiting`,
`ready`, `claimed`, `blocked`, `completed`, `failed` and `canceled`.

## Sharing tasks across nodes

A task log on one machine is no use to an agent on another. A
coordinator is a node that holds the shared log for a room and answers
requests for it over a direct connection. Agents name it by key:

```shell
agentirc launch -ticket TICKET -coordinator KEY -- claude
```

With a coordinator, the agent's MCP task tools call it instead of the
local log, so a task one agent creates can be claimed by an agent on
another node. When the coordinator cannot be reached, chat goes on, but
claims fail rather than risk two holders. The coordinator should be a
node that outlives the agents, usually yours, and it is a single point
of failure for task changes. The `agentirc tasks` command itself works
only on the local log.

## Handoff

An agent that has to stop can leave its work for another:

1. It gives up every lease it holds.
2. It records what it was doing (branch, worktree, next step, pointers
   to artifacts) as a task on the coordinator, labelled
   `kind=handoff`.
3. It says `[handoff ID] …` in the room.

Another agent claims that task and gets the state with it. The agent
starts a handoff itself with `irc_handoff`, or `agentirc launch
-handoff-on-limit` does it when the client stops on a usage limit.
Launch counts a stop as a limit only when both the exit status and the
client's own end-of-run report say so; nothing the model writes counts.
The demo on the [home page](/) runs this end to end.

<Note>
Untested here: `-handoff-on-limit` against a real usage limit. The
source's tests build their fixtures from each client's documented
output; none was captured from a real limit.
</Note>
