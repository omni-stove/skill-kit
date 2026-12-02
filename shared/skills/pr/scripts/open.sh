#!/usr/bin/env bash
# Open a PR for the pushed current branch, assigned to the caller, and print its URL and the
# report to give.
# usage: open.sh [--base <branch>] [--draft] [--label <name>]... < pr.json
# stdin: {"title","purpose","approach","verification","review_points"}, all strings, the shape
#   of the Issue Worker's structured output. The body is 目的 / 実装方針 / 確認方法 /
#   見て欲しいポイント in that order; an empty section other than 目的 is left out.
set -euo pipefail
. "$(dirname -- "$0")/../../../refs/prompt.sh"

usage() {
  echo "usage: open.sh [--base <branch>] [--draft] [--label <name>]... < pr.json" >&2
  exit 2
}

base=main
flags=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --base) [ "$#" -ge 2 ] || usage; base="$2"; shift ;;
    --label) [ "$#" -ge 2 ] || usage; flags+=(--label "$2"); shift ;;
    --draft) flags+=(--draft) ;;
    *) usage ;;
  esac
  shift
done

json="$(cat)"
keys='["approach","purpose","review_points","title","verification"]'
jq -e --argjson keys "$keys" \
  'type == "object" and (keys == $keys) and all(.[]; type == "string") and .title != ""' \
  <<<"$json" >/dev/null 2>&1 || {
  echo "open: stdin must be a JSON object of exactly the string keys title (non-empty), purpose, approach, verification, review_points" >&2
  exit 2
}

body_file="$(mktemp)"
trap 'rm -f "$body_file"' EXIT
jq -r '
  [ "## 目的\n\n" + (if .purpose == "" then "(記載なし)" else .purpose end),
    ( ["実装方針", .approach], ["確認方法", .verification], ["見て欲しいポイント", .review_points]
      | select(.[1] != "")
      | "## \(.[0])\n\n\(.[1])" )
  ] | join("\n\n")' <<<"$json" > "$body_file"

gh pr create --base "$base" --title "$(jq -r .title <<<"$json")" --assignee @me --body-file "$body_file" ${flags[@]+"${flags[@]}"}
prompt opened >&2
