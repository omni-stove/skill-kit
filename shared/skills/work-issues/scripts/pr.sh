#!/usr/bin/env bash
# Push the current branch and open a PR that closes the issue, assigned to the caller, then
# print its URL and what to do next. What the PR leaves unimplemented is commented on the open
# sibling issue titled 残り作業; with none, or when that fails, it says to return it instead.
# usage: pr.sh <issue> <title> <body> [<unimplemented>]
set -euo pipefail
. "$(dirname -- "$0")/../../../refs/prompt.sh"
gh() { command "${GH_CMD:-gh}" "$@"; }

{ [ $# -eq 3 ] || [ $# -eq 4 ]; } && [[ "$1" =~ ^[0-9]+$ ]] && [ -n "$2" ] && [ -n "$3" ] || { echo "usage: pr.sh <issue> <title> <body> [<unimplemented>]" >&2; exit 2; }
[ -z "$(git status --porcelain)" ] || { echo "pr: uncommitted changes — commit them, then rerun" >&2; exit 1; }
git push -u origin HEAD >&2
url="$(gh pr create --title "$2" --assignee @me --body "$3

Closes #$1")"
echo "$url"
if [ -n "${4:-}" ]; then
  # A failure here must not end the script: rerunning it would open the PR again
  noted=
  if parent="$(gh api "repos/{owner}/{repo}/issues/$1/parent" --jq .number 2>/dev/null)" &&
    leftover="$(gh api --paginate "repos/{owner}/{repo}/issues/$parent/sub_issues" \
      --jq '.[] | select(.state == "open" and .title == "残り作業") | .number')"; then
    leftover="${leftover%%$'\n'*}"
    if [ -n "$leftover" ] && [ "$leftover" != "$1" ]; then
      gh issue comment "$leftover" --body "#$1 の要求のうち、$url で実装しなかったもの。

$4" >/dev/null && noted=1
    fi
  fi
  [ -n "$noted" ] || { prompt unnoted >&2; exit 0; }
fi
prompt opened >&2
