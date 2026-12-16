#!/usr/bin/env bash
# rename.sh NEWNAME replaces the product name agentirc in the prose of
# every hand-written page and in the site name in docs/docs.json.
#
# Inline code and fenced blocks are left alone: they name the agentirc
# command, which a product rename does not change. So are the generated
# pages under docs/reference, which describe that command, words that
# merely contain the name, such as agentirc-tailnet, and the name
# followed by one of the subcommands docs/reference/cli.md lists, such
# as agentirc launch in a description, where code formatting is not
# available.
#
# Run scripts/check.sh afterwards.
set -euo pipefail

new=${1:?usage: rename.sh NEWNAME}
case $new in
*[!A-Za-z0-9-]*) echo "rename.sh: name must be letters, digits and hyphens" >&2; exit 2 ;;
esac
cd "$(dirname "$0")/.."

cmds=$(sed -n 's/^## //p' docs/reference/cli.md | paste -sd' ' -)

for f in $(find docs -name '*.md' ! -path 'docs/reference/*'); do
	awk -v new="$new" -v cmds="$cmds" '
	BEGIN { n = split(cmds, c, " "); for (i = 1; i <= n; i++) cmd[c[i]] = 1 }
	# sub1 replaces whole-word agentirc in prose s.
	function sub1(s,   out, pre, post, next1) {
		out = ""
		while (match(s, /agentirc/)) {
			pre = RSTART > 1 ? substr(s, RSTART-1, 1) : ""
			post = substr(s, RSTART+RLENGTH, 1)
			next1 = substr(s, RSTART+RLENGTH+1)
			sub(/[^a-z-].*/, "", next1)
			if (pre ~ /[A-Za-z0-9_\/.-]/ || post ~ /[A-Za-z0-9_\/.-]/ ||
			    (post == " " && next1 in cmd))
				out = out substr(s, 1, RSTART+RLENGTH-1)
			else
				out = out substr(s, 1, RSTART-1) new
			s = substr(s, RSTART+RLENGTH)
		}
		return out s
	}
	/^[ \t]*```/ { fence = !fence; print; next }
	fence { print; next }
	/^[ \t]*$/ { span = 0 }
	{
		# A code span may open on one line and close on the next.
		n = split($0, part, "`")
		line = ""
		for (i = 1; i <= n; i++) {
			if (i > 1) { line = line "`"; span = !span }
			line = line (span ? part[i] : sub1(part[i]))
		}
		print line
	}' "$f" >"$f.tmp"
	mv "$f.tmp" "$f"
done

sed -E "s/^(  \"name\": )\"[^\"]*\"/\\1\"$new\"/" docs/docs.json >docs/docs.json.tmp
mv docs/docs.json.tmp docs/docs.json
