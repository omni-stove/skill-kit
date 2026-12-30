#!/usr/bin/env bash
# PreToolUse (Bash) hook for this repo: block a command that rewrites a file by sed -i, perl -i,
# or a Python/Node script that both reads and writes files. Takes the hook input JSON on stdin;
# exits 2 with the reason on stderr to block, 0 with no output otherwise.

cmd="$(jq -r '.tool_input.command // ""')" || exit 2

in_place=(
  '(^|[^[:alnum:]_-])g?sed[[:space:]]([^|;&]*[[:space:]])?(-[a-zA-Z]*i|--in-place)'
  # Only the switches that can precede i in a bundle: any letter would take -Mstrict for -i.
  '(^|[^[:alnum:]_-])perl[[:space:]]([^|;&]*[[:space:]])?-[0-9acnplsw]*i'
)
write="write_text|write_bytes|writeFile|appendFile|open\([^)]*,[[:space:]]*(mode=)?['\"][rbt]*[wax+]"
read="\.read\(|\.readlines\(|read_text|read_bytes|readFile|['\"]r[bt]?\+"

deny() {
  echo "Change files with Edit, and create them with Write. If Edit does not suit the change, ask the user before using a script." >&2
  exit 2
}

for p in "${in_place[@]}"; do
  grep -qE -- "$p" <<<"$cmd" && deny
done
# A write alone does not tell: a script that only writes is saving its results.
grep -qE -- "$write" <<<"$cmd" && grep -qE -- "$read" <<<"$cmd" && deny
exit 0
