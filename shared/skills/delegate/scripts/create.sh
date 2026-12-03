#!/usr/bin/env bash
# Create one child issue linked to its parent and print its URL.
#   create.sh --parent <number> [--after <number>[,<number>...]] <bug|implementation> <title> --task <text> --check <text>
#   create.sh --parent <number> manual <title> --task <text> --check <text>
#   create.sh --parent <number> leftover
# The body is a parent line, then the task and how a person checks it done, under fixed headings.
# Without --after the label goes on at creation, so the worker's labeled event fires exactly once.
# With --after the issue is marked blocked by those issues (GitHub's issue dependencies); a bug or
# implementation is filed unlabeled, a bug also getting the Bug issue type, so its label can be
# added once they close. With ISSUE_WORKER=off every bug and implementation is filed that way, so
# no worker starts it and it is done on this machine. A manual issue is for the user, not the
# worker, so it is always labeled, and is blocked by every child the parent already has; the
# parent takes only one, filed last. The leftover issue, titled 残り作業, collects as comments what the
# other children leave unimplemented; it is unlabeled and blocked by every child but the manual one.
# An open one the parent already has gets the blockers it lacks instead, and an open manual issue is
# made to wait on it. With fewer than two such children none is filed and nothing is printed.
set -euo pipefail

usage() { echo "usage: create.sh --parent <number> [--after <number>[,<number>...]] <bug|implementation> <title> --task <text> --check <text> | create.sh --parent <number> manual <title> --task <text> --check <text> | create.sh --parent <number> leftover" >&2; exit 2; }
[ "${1:-}" = "--parent" ] && [[ "${2:-}" =~ ^[0-9]+$ ]] || usage
parent="$2"
shift 2
after=
if [ "${1:-}" = "--after" ]; then
  [[ "${2:-}" =~ ^[0-9]+(,[0-9]+)*$ ]] || usage
  after="$2"
  shift 2
fi
# The worker may already be running once the issue exists; a failed link is a warning so the
# caller does not file the issue again.
issue_id() { "${GH_CMD:-gh}" api "repos/{owner}/{repo}/issues/$1" --jq .id; }
link() {
  local id
  id="$(issue_id "${1##*/}")" &&
    "${GH_CMD:-gh}" api --method POST "repos/{owner}/{repo}/issues/${parent}/sub_issues" -F "sub_issue_id=${id}" >/dev/null ||
    echo "warning: could not link $1 as a sub-issue of #${parent}" >&2
}
block() {
  local id
  id="$(issue_id "$2")" &&
    "${GH_CMD:-gh}" api --method POST "repos/{owner}/{repo}/issues/$1/dependencies/blocked_by" -F "issue_id=${id}" >/dev/null ||
    echo "warning: could not mark #$1 as blocked by #$2" >&2
}

if [ "${1:-}" = leftover ]; then
  [ $# -eq 1 ] && [ -z "$after" ] || usage
  children="$("${GH_CMD:-gh}" api "repos/{owner}/{repo}/issues/${parent}/sub_issues" --paginate \
    --jq '.[] | (if any(.labels[]; .name == "manual") then "manual" elif .title == "残り作業" then "leftover" else "work" end) as $k
          | "\(.number)\t\($k)\t\(.state)\t\(.html_url)"')"
  work="$(awk -F '\t' '$2 == "work" { print $1 }' <<< "$children")"
  manual="$(awk -F '\t' '$2 == "manual" && $3 == "open" { print $1; exit }' <<< "$children")"
  url="$(awk -F '\t' '$2 == "leftover" && $3 == "open" { print $4; exit }' <<< "$children")"
  if [ -z "$url" ]; then
    [ "$(awk 'NF { n++ } END { print n + 0 }' <<< "$work")" -ge 2 ] || exit 0
    url="$("${GH_CMD:-gh}" issue create --title "残り作業" --body "親: #${parent}

## やること

兄弟 Issue で実装しなかった要求がこの Issue のコメントに集まる。各項目を今のコードで確かめて「やる / 解消済み / もう不要」に分け、やるものを 1 本の PR にする。やるものが無ければ、理由をコメントして completed で閉じる。

## 確認方法

各項目に、実装した PR か、実装しない理由がある。")"
    link "$url"
  fi
  echo "$url"
  number="${url##*/}"
  has="$("${GH_CMD:-gh}" api --paginate "repos/{owner}/{repo}/issues/${number}/dependencies/blocked_by" --jq '.[].number')"
  for n in $work; do grep -qx "$n" <<< "$has" || block "$number" "$n"; done
  if [ -n "$manual" ]; then
    has="$("${GH_CMD:-gh}" api --paginate "repos/{owner}/{repo}/issues/${manual}/dependencies/blocked_by" --jq '.[].number')"
    grep -qx "$number" <<< "$has" || block "$manual" "$number"
  fi
  exit 0
fi

[ $# -eq 6 ] && [ "$3" = --task ] && [ -n "$4" ] && [ "$5" = --check ] && [ -n "$6" ] || usage
type="$1"
title="$2"
body="親: #${parent}

## やること

$4

## 確認方法

$6"
case "$type" in bug|implementation|manual) ;; *) usage ;; esac

if [ "$type" = manual ]; then
  [ -z "$after" ] || usage
  children="$("${GH_CMD:-gh}" api "repos/{owner}/{repo}/issues/${parent}/sub_issues" --paginate --jq '.[] | "\(.number)\t\([.labels[].name] | join(","))"')"
  existing="$(printf '%s\n' "$children" | awk -F '\t' '$2 ~ /(^|,)manual(,|$)/ { print $1; exit }')"
  [ -z "$existing" ] || { echo "create.sh: #${parent} already has manual issue #${existing}; add these steps to it with gh issue edit ${existing} instead" >&2; exit 1; }
  after="$(printf '%s\n' "$children" | cut -f1 | paste -sd, -)"
  # Repos set up for the worker have bug and implementation but not this one; it already exists after the first run.
  "${GH_CMD:-gh}" label create manual --description "Done by hand on the user's machine, not by the issue worker" >/dev/null 2>&1 || true
fi
unlabeled=
if [ "$type" != manual ] && { [ -n "$after" ] || [ "${ISSUE_WORKER:-}" = off ]; }; then unlabeled=1; fi
if [ -n "$unlabeled" ]; then
  url="$("${GH_CMD:-gh}" issue create --title "$title" --body "$body")"
else
  url="$("${GH_CMD:-gh}" issue create --title "$title" --body "$body" --label "$type")"
fi
echo "$url"
number="${url##*/}"

link "$url"
for a in ${after//,/ }; do block "$number" "$a"; done
if [ -n "$unlabeled" ] && [ "$type" = bug ]; then
  "${GH_CMD:-gh}" api --method PATCH "repos/{owner}/{repo}/issues/${number}" -f type=Bug >/dev/null ||
    echo "warning: could not set the Bug type on ${url}; it will be labeled implementation when unblocked" >&2
fi
