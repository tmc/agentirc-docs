# agentirc docs

The user-facing documentation site for agentirc. Pages live in `docs/`
as Markdown that both md2html and Mintlify render; `docs/docs.json` is
the navigation.

Preview locally:

	md2html -http :8080 -nav docs

## Contributing

- Write to [STYLE.md](STYLE.md), the house style guide.
- Pages are checked against the agentirc revision in `SOURCE_REV`.
  `ledger/claims/` cites each page's claims at file:line.
  `ledger/samples/` holds recorded runs (`run.sh`, `output.txt`,
  `REVISION`) for the samples that were run on loopback: the home page
  demo, install, first room, agents (`launch -n` previews only), invite
  a person (with `nc` standing in for an IRC client), and the concept
  pages asks, inspector, room rules, signed lines, tasks and handoff,
  and verdicts and pins, plus the guides hillclimb, parser race,
  constitutions (its tests only) and hardening. In `output.txt`, a line
  that begins `# annotation, not program output:` was written by the
  verifier; every other line is what the commands printed, with keys,
  paths and ports replaced by placeholders. Keys, rooms and
  tickets, status and comparison have no runnable sample.
- Seven pages have parts that were not run, each marked "Untested
  here:" on the page: agents, invite a person, asks, tasks and handoff,
  constitutions, parser race, and two machines (none of it run).
  `scripts/check.sh` lists them.
- `ledger/claims/` and `ledger/samples/*/REVISION` name the revision
  as `SOURCE_REV`; each `REVISION` also records the tree its sample ran
  at. If the owner re-signs the same tree, run
  `scripts/set-source-rev.sh REV` to move `SOURCE_REV` and every hash
  and pseudo-version that cites it. A different tree means running the
  samples again; the script refuses it.
- The pages under `docs/reference/` are generated: change
  `scripts/gen-reference` or `scripts/notes/` and regenerate, never the
  pages.
- Run `scripts/check.sh` before every commit. It needs an agentirc
  repository in `$AGENTIRC_SRC` (default `../agentirc`) for the
  reference snapshot diff.
- To rename the product, run `scripts/rename.sh NEWNAME`; STYLE.md says
  what it leaves alone.
