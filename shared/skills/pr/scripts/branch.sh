#!/usr/bin/env bash
# Create a branch from origin/<base> and switch to it, carrying uncommitted changes along,
# then print the next step on stderr. Exits 1 when the name is taken locally or on origin.
# usage: branch.sh <new-branch> [base-branch]   (default: main)
set -euo pipefail
. "$(dirname -- "$0")/../../../refs/prompt.sh"

[ "$#" -ge 1 ] && [ "$#" -le 2 ] || { echo "usage: branch.sh <new-branch> [base-branch]" >&2; exit 2; }
branch="$1"
base="${2:-main}"

taken() {
  echo "branch: $branch already exists $1; rerun with another name" >&2
  exit 1
}

if git show-ref --verify --quiet "refs/heads/$branch"; then
  taken locally
fi
# origin is asked because only the base is fetched, so a tracking ref may be missing. Left
# undetected, push.sh would merge the unrelated remote branch into this one.
remote="$(git ls-remote --heads origin "refs/heads/$branch")"
[ -z "$remote" ] || taken "on origin"

git switch -c "$branch" "origin/$base" >&2
prompt branched >&2
