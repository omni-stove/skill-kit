#!/usr/bin/env bash
# Comment why an issue needs no change, close it as completed, remove its worktree
# under <main checkout>-work-issues/ and its branch when nothing is left in them, then say what to do next.
# usage: settle.sh <issue> <reasons>
set -euo pipefail
. "$(dirname -- "$0")/../../../refs/prompt.sh"
gh() { command "${GH_CMD:-gh}" "$@"; }

[ $# -eq 2 ] && [[ "$1" =~ ^[0-9]+$ ]] && [ -n "$2" ] || { echo "usage: settle.sh <issue> <reasons>" >&2; exit 2; }
gh issue comment "$1" --body "$2" >/dev/null
gh issue close "$1" --reason completed >/dev/null
main="$(git worktree list --porcelain | sed -n '1s/^worktree //p')"
dir="$main-work-issues/$1"
# The caller stands in the worktree being removed, so git runs from the main checkout; the prompt is
# read first, since $0 may resolve inside it
next="$(prompt settled number="$1")"
if git worktree list --porcelain | grep -qxF "worktree $dir"; then
  git -C "$main" worktree remove "$dir" 2>/dev/null && git -C "$main" branch -D "issue-$1" >/dev/null 2>&1 \
    || echo "settle: $dir holds changes or untracked files, so it is kept" >&2
  rmdir "$main-work-issues" 2>/dev/null || true
fi
printf '%s\n' "$next" >&2
