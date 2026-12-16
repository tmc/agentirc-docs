#!/usr/bin/env bash
# docs/concepts/tasks-and-handoff.md, "Claim, work, finish", in an empty directory.
set -eu
agentirc tasks create -dir work -topic '#build' 'write the release notes'
agentirc tasks create -dir work -topic '#build' 'tag v1.2'
agentirc tasks claim -dir work -topic '#build' -ready
echo '--- claims while claimed:'; ls work/claims
agentirc tasks complete -dir work -topic '#build' 1 'notes are in NOTES.md'
agentirc tasks ls -dir work -state all
echo '--- ls without -state:'; agentirc tasks ls -dir work
agentirc tasks run -dir work -topic '#build' -ready \
	-- sh -c 'echo working on task $AGENTIRC_TASK'
echo "--- claims dir:"; ls work/claims 2>&1 || true
