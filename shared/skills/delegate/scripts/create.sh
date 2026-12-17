#!/usr/bin/env bash
# Create one child issue linked to its parent and print its URL.
#   create.sh --parent <number> [--after <number>[,<number>...]] <bug|implementation> <title> --task <text> --check <text>
#   create.sh --parent <number> manual <title> --task <text> --check <text>
#   create.sh --parent <number> leftover
#   create.sh --parent <number> reuse <number>
# The body is a parent line, then the task and how a person checks it done, under fixed headings.
# Without --after the label goes on at creation, so the worker's labeled event fires exactly once.
# With --after the issue is marked blocked by those issues (GitHub's issue dependencies); a bug or
# implementation is filed unlabeled, a bug also getting the Bug issue type, so its label can be
# added once they close. With ISSUE_WORKER=off every bug and implementation is filed that way, so
# no worker starts it and it is done on this machine. A manual issue is for the user, not the
# worker, so it is always labeled, and is blocked by the parent's open leftover issue alone; the
# parent takes only one open one, filed after that. The leftover issue, titled 残り作業, collects as comments what the
# other children leave unimplemented; it is unlabeled and blocked by every child but the manual one.
# An open one the parent already has gets the blockers it lacks instead. Under a parent with
# no such child none is filed, and the manual issue waits on nothing.
# Every issue it creates takes the parent's assignees. reuse makes an existing issue a child as it
# stands, so the leftover issue waits on it too; it refuses one that is another issue's child.
set -euo pipefail

usage() { echo "usage: create.sh --parent <number> [--after <number>[,<number>...]] <bug|implementation> <title> --task <text> --check <text> | create.sh --parent <number> manual <title> --task <text> --check <text> | create.sh --parent <number> leftover | create.sh --parent <number> reuse <number>" >&2; exit 2; }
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
assignees="$("${GH_CMD:-gh}" issue view "$parent" --json assignees --jq '[.assignees[].login] | join(",")')"
create() {
  if [ -n "$assignees" ]; then
    "${GH_CMD:-gh}" issue create "$@" --assignee "$assignees"
  else
    "${GH_CMD:-gh}" issue create "$@"
  fi
}

if [ "${1:-}" = reuse ]; then
  [ $# -eq 2 ] && [[ "$2" =~ ^[0-9]+$ ]] && [ -z "$after" ] || usage
  url="$("${GH_CMD:-gh}" issue view "$2" --json url --jq .url)"
  # The parent endpoint answers 404 for an issue with none.
  current="$("${GH_CMD:-gh}" api "repos/{owner}/{repo}/issues/$2/parent" --jq .number 2>/dev/null || true)"
  if [ -n "$current" ] && [ "$current" != "$parent" ]; then
    echo "create.sh: #$2 is already a child of #${current} and cannot be reused under #${parent}; make the issues that need it wait on it with --after $2 instead" >&2
    exit 1
  fi
  if [ -z "$current" ]; then
    if ! id="$(issue_id "$2")" ||
      ! "${GH_CMD:-gh}" api --method POST "repos/{owner}/{repo}/issues/${parent}/sub_issues" -F "sub_issue_id=${id}" >/dev/null; then
      echo "create.sh: could not link #$2 as a sub-issue of #${parent}" >&2
      exit 1
    fi
  fi
  echo "$url"
  exit 0
fi

if [ "${1:-}" = leftover ]; then
  [ $# -eq 1 ] && [ -z "$after" ] || usage
  children="$("${GH_CMD:-gh}" api "repos/{owner}/{repo}/issues/${parent}/sub_issues" --paginate \
    --jq '.[] | (if any(.labels[]; .name == "manual") then "manual" elif .title == "残り作業" then "leftover" else "work" end) as $k
          | "\(.number)\t\($k)\t\(.state)\t\(.html_url)"')"
  work="$(awk -F '\t' '$2 == "work" { print $1 }' <<< "$children")"
  url="$(awk -F '\t' '$2 == "leftover" && $3 == "open" { print $4; exit }' <<< "$children")"
  if [ -z "$url" ]; then
    # With nothing to wait on it would never close, and the manual issue would wait on it forever
    [ -n "$work" ] || exit 0
    url="$(create --title "残り作業" --body "親: #${parent}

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
  children="$("${GH_CMD:-gh}" api "repos/{owner}/{repo}/issues/${parent}/sub_issues" --paginate --jq '.[] | "\(.number)\t\([.labels[].name] | join(","))\t\(.state == "open" and .title == "残り作業")\t\(.state)"')"
  existing="$(printf '%s\n' "$children" | awk -F '\t' '$2 ~ /(^|,)manual(,|$)/ && $4 == "open" { print $1; exit }')"
  [ -z "$existing" ] || { echo "create.sh: #${parent} already has manual issue #${existing}; add these steps to it with gh issue edit ${existing} instead" >&2; exit 1; }
  after="$(printf '%s\n' "$children" | awk -F '\t' '$3 == "true" { print $1; exit }')"
  [ -n "$after" ] || [ -z "$children" ] || { echo "create.sh: #${parent} has no open 残り作業 issue for the manual issue to wait on — run create.sh --parent ${parent} leftover, then rerun" >&2; exit 1; }
  # Repos set up for the worker have bug and implementation but not this one; it already exists after the first run.
  "${GH_CMD:-gh}" label create manual --description "Done by hand on the user's machine, not by the issue worker" >/dev/null 2>&1 || true
fi
unlabeled=
if [ "$type" != manual ] && { [ -n "$after" ] || [ "${ISSUE_WORKER:-}" = off ]; }; then unlabeled=1; fi
if [ -n "$unlabeled" ]; then
  url="$(create --title "$title" --body "$body")"
else
  url="$(create --title "$title" --body "$body" --label "$type")"
fi
echo "$url"
number="${url##*/}"

link "$url"
for a in ${after//,/ }; do block "$number" "$a"; done
if [ -n "$unlabeled" ] && [ "$type" = bug ]; then
  "${GH_CMD:-gh}" api --method PATCH "repos/{owner}/{repo}/issues/${number}" -f type=Bug >/dev/null ||
    echo "warning: could not set the Bug type on ${url}; it will be labeled implementation when unblocked" >&2
fi
