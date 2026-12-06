#!/usr/bin/env bash
# File a task that one issue covers as that issue alone, with no parent, and print its URL.
#   single.sh <bug|implementation> <title> --task <text> --check <text>
#   single.sh --issue <number> <bug|implementation> --task <text> --check <text>
# The first creates the issue; the second comments the task and check on an existing open issue
# and labels it. The body is the task and how a person checks it done, under fixed headings.
# With ISSUE_WORKER=off the label is left off, a bug getting the Bug issue type, so no worker starts it.
set -euo pipefail
. "$(dirname -- "$0")/../../../refs/prompt.sh"

usage() { echo "usage: single.sh <bug|implementation> <title> --task <text> --check <text> | single.sh --issue <number> <bug|implementation> --task <text> --check <text>" >&2; exit 2; }
issue=
if [ "${1:-}" = --issue ]; then
  [[ "${2:-}" =~ ^[0-9]+$ ]] || usage
  issue="$2"
  shift 2
  [ $# -eq 5 ] || usage
  type="$1"
  shift
else
  [ $# -eq 6 ] || usage
  type="$1"
  title="$2"
  shift 2
fi
[ "$1" = --task ] && [ -n "$2" ] && [ "$3" = --check ] && [ -n "$4" ] || usage
case "$type" in bug|implementation) ;; *) usage ;; esac
body="## やること

$2

## 確認方法

$4"

label=(--label "$type")
[ "${ISSUE_WORKER:-}" != off ] || label=()
if [ -n "$issue" ]; then
  state="$("${GH_CMD:-gh}" issue view "$issue" --json state --jq .state)"
  [ "$state" = "OPEN" ] || { echo "single: #${issue} is $state and cannot take the task" >&2; exit 1; }
  "${GH_CMD:-gh}" issue comment "$issue" --body "$body" >/dev/null
  # The comment goes on before the label, so the worker it starts reads the task.
  [ ${#label[@]} -eq 0 ] || "${GH_CMD:-gh}" issue edit "$issue" --add-label "$type" >/dev/null
  url="$("${GH_CMD:-gh}" issue view "$issue" --json url --jq .url)"
else
  url="$("${GH_CMD:-gh}" issue create --title "$title" --body "$body" ${label[@]+"${label[@]}"})"
fi
echo "$url"
number="${url##*/}"
if [ ${#label[@]} -eq 0 ] && [ "$type" = bug ]; then
  "${GH_CMD:-gh}" api --method PATCH "repos/{owner}/{repo}/issues/${number}" -f type=Bug >/dev/null ||
    echo "warning: could not set the Bug type on ${url}" >&2
fi
if [ "${ISSUE_WORKER:-}" = off ]; then prompt single-local >&2; else prompt single >&2; fi
