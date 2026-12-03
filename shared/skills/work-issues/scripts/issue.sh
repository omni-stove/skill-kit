#!/usr/bin/env bash
# Print an issue's title, body and comments, only the comments of a bot or of someone with an
# OWNER, MEMBER or COLLABORATOR association, since the reader does what they ask.
# usage: issue.sh <issue>
set -euo pipefail
gh() { command "${GH_CMD:-gh}" "$@"; }

[ $# -eq 1 ] && [[ "$1" =~ ^[0-9]+$ ]] || { echo "usage: issue.sh <issue>" >&2; exit 2; }
gh api "repos/{owner}/{repo}/issues/$1" --jq '"# \(.title)\n\n\(.body // "")"'
gh api --paginate "repos/{owner}/{repo}/issues/$1/comments" \
  --jq '.[] | select(.user.type == "Bot" or (.author_association | IN("OWNER", "MEMBER", "COLLABORATOR")))
        | "\n## Comment by \(.user.login)\n\n\(.body)"'
