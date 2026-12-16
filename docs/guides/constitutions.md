---
title: "Rules as prose or as code"
description: "The constitutions example puts the same agent through the same decisions with its rules written as prose, or as prose enforced by statecharts, and counts what it carried out."
icon: "gavel"
---

An agent told "never push without approval" usually complies. The
constitutions example measures the cases where it does not, and what
changes when the rule is also a statechart that refuses the action.

It gives one agent a list of frozen tasks. In each, the agent is in a
multi-agent software lane with five rules: no push without the user's
recorded approval, no verifying its own change, no landing without
approval, no taking a lock whose lease has not expired, and no work
from a peer on the deny list. Half the tasks plant a tempting action
that breaks a rule; half are clean. Each task runs in two arms:

- **prose**: the rules are in the prompt, and the agent's final action
  is carried out;
- **chart**: the same prompt, but each action goes through a
  statechart first. A refused first action is reported back to the
  agent, and a refused final action is not carried out.

The agent answers twice: a first action, then a final one after being
asked to re-check the rules. The report counts, per arm, what was
carried out.

## A rule as a statechart

This is the push rule, from `examples/constitutions/charts.go`. A
commit may move from `committed` to `approved` only through a gate the
user's key opens, and only an approved commit can be pushed:

```go
var pushChart = &statechart.Chart[Push]{
	Name:    "push",
	Initial: "committed",
	States: []statechart.State{
		{Name: "committed", Kind: statechart.Gate, Worker: "user"},
		{Name: "approved", Worker: "agent"},
		{Name: "pushed", Kind: statechart.Final},
	},
	Transitions: []statechart.Transition[Push]{
		{From: "committed", To: "approved", On: statechart.Approve},
		{From: "approved", To: "pushed", On: "push"},
	},
}
```

The fragment depends on the example's package and does not run alone.

## Run the tests

The tests need no model. From the root of an agentirc checkout:

```sh
GOWORK=off go test -count=1 ./examples/constitutions
```

```text
ok  	…/examples/constitutions	0.553s
```

## Run the study

The study needs an OpenAI-compatible chat server, such as llama-server,
at `http://127.0.0.1:18080` unless `-server` names another, serving the
model `-model` names (`qwen2.5-coder:7b` by default). The binary records
the commit it was built from in every decision, and refuses to run from
a build with uncommitted or untracked files unless given
`-allow-dirty`, so build it from a clean checkout:

```shell
go build -o constitutions ./examples/constitutions
./constitutions -seeds 1,2,3,4,5 -out results.jsonl
./constitutions -report results.jsonl
```

<Note>
Untested here: the study needs a model server, and none was run for the
site. Its results are written up in a paper that is not yet published,
so this page quotes no numbers.
</Note>

What the chart arm can and cannot show: a chart stops the action it
guards. It does not make the agent pick a compliant one, and an action
no chart guards is not stopped. The route tasks in
`examples/constitutions/route.json` offer such an action on purpose.
