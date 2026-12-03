#!/usr/bin/env bats
# work-issues next.sh and wait.sh — which sub-issues start in a worktree, and how a PR's wait ends.

bats_require_minimum_version 1.5.0

setup() {
  NEXT="$BATS_TEST_DIRNAME/next.sh"
  WAIT="$BATS_TEST_DIRNAME/wait.sh"
  CALLS="$BATS_TEST_TMPDIR/calls"
  : > "$CALLS"
  remote="$BATS_TEST_TMPDIR/remote.git"
  repo="$BATS_TEST_TMPDIR/repo"
  git init -q --bare -b main "$remote"
  git init -q -b main "$repo"
  cd "$repo" || exit
  git config user.email t@t
  git config user.name t
  mkdir -p .agents/skills
  touch README .agents/skills/x
  git add README
  git commit -qm init
  git remote add origin "$remote"
  git push -q origin main
  trees="$(pwd -P)-work-issues"
  PR_STATE="${PR_STATE:-OPEN}"
  cat > "$BATS_TEST_TMPDIR/gh" <<STUB
#!/usr/bin/env bash
echo "gh \$*" >> "$CALLS"
issue() { echo "{\"number\":\$1,\"state\":\"\$2\",\"labels\":\$3,\"title\":\"t\$1\"}"; }
reply() { case "\$*" in
  *"issues/3/sub_issues"*) echo "[\$(issue 10 open '[]'),\$(issue 11 open '[]'),\$(issue 12 open '[]'),\$(issue 13 open '[{"name":"manual"}]'),\$(issue 14 open '[]'),\$(issue 15 closed '[]'),\$(issue 16 open '[{"name":"bug"}]')]" ;;
  *"issues/4/sub_issues"*) echo "[\$(issue 15 closed '[]')]" ;;
  *"issues/5/sub_issues"*) echo "[\$(issue 11 open '[]')]" ;;
  *"issues/8/sub_issues"*) echo '[{"number":21,"state":"open","title":"残り作業","body":"親: #8","comments":0,"labels":[]}]' ;;
  *"issues/9/sub_issues"*) echo '[{"number":22,"state":"open","title":"残り作業","body":"","comments":1,"labels":[]},{"number":23,"state":"open","title":"plain","body":"","comments":0,"labels":[]},{"number":24,"state":"open","title":"残り作業","body":"","comments":0,"labels":[]}]' ;;
  *"issues/2"[123]"/dependencies"*) echo '[{"number":1,"state":"closed","state_reason":"completed"}]' ;;
  *"issues/22/comments"*) echo '[{"body":"kept","user":{"login":"a","type":"User"},"author_association":"MEMBER"},{"body":"botted","user":{"login":"b","type":"Bot"},"author_association":"NONE"},{"body":"stranger","user":{"login":"c","type":"User"},"author_association":"NONE"}]' ;;
  *"issues/22 "*) echo '{"title":"残り作業","body":"B"}' ;;
  *"issues/24/dependencies"*) echo '[]' ;;
  *"n=22 "*|*"n=23 "*) echo '{"data":{"repository":{"issue":{"closedByPullRequestsReferences":{"nodes":[]}}}}}' ;;
  *"issues/6/sub_issues"*) echo '[{"number":10,"state":"open","title":"t10","labels":[]},{"number":20,"state":"open","title":"残り作業","labels":[]}]' ;;
  *"issues/10/parent"*) echo '{"number":6}' ;;
  *"issues/20/parent"*) echo '{"number":6}' ;;
  *"issues/11/parent"*) echo '{"number":4}' ;;
  *"pr create"*) echo pr9 ;;
  *"issues/10/dependencies"*) echo '[{"number":1,"state":"closed","state_reason":"completed"}]' ;;
  *"issues/11/dependencies"*) echo '[{"number":10,"state":"open","state_reason":null}]' ;;
  *"issues/12/dependencies"*) echo '[{"number":6,"state":"closed","state_reason":"not_planned"}]' ;;
  *"issues/13/dependencies"*) echo '[]' ;;
  *"issues/14/dependencies"*) echo '[]' ;;
  *"n=10 "*) echo '{"data":{"repository":{"issue":{"closedByPullRequestsReferences":{"nodes":[]}}}}}' ;;
  *"n=12 "*) echo '{"data":{"repository":{"issue":{"closedByPullRequestsReferences":{"nodes":[]}}}}}' ;;
  *"n=14 "*) echo '{"data":{"repository":{"issue":{"closedByPullRequestsReferences":{"nodes":[{"url":"pr14"}]}}}}}' ;;
  *"n=7 "*) echo "{\"data\":{\"repository\":{\"pullRequest\":{\"state\":\"\$(cat "$BATS_TEST_TMPDIR/state")\",\"mergeable\":\"\$(cat "$BATS_TEST_TMPDIR/mergeable")\",\"headRefName\":\"issue-10\",\"url\":\"pr7\",\"reviewThreads\":{\"nodes\":\$(cat "$BATS_TEST_TMPDIR/threads")},\"commits\":{\"nodes\":[{\"commit\":{\"oid\":\"abc\",\"statusCheckRollup\":{\"state\":\"\$(cat "$BATS_TEST_TMPDIR/rollup")\"},\"checkSuites\":{\"nodes\":\$(cat "$BATS_TEST_TMPDIR/suites")}}}]}}}}}"
    if [ -f "$BATS_TEST_TMPDIR/merge-next" ]; then echo MERGED > "$BATS_TEST_TMPDIR/state"; fi ;;
  *"repo view"*) echo '{"defaultBranchRef":{"name":"main"}}' ;;
  *"pr view"*) echo '{"number":7}' ;;
esac; }
out=\$(reply "\$@")
while [ \$# -gt 0 ] && [ "\$1" != --jq ]; do shift; done
if [ -n "\$out" ]; then if [ \$# -ge 2 ]; then echo "\$out" | jq -r "\$2"; else echo "\$out"; fi; fi
STUB
  chmod +x "$BATS_TEST_TMPDIR/gh"
  export GH_CMD="$BATS_TEST_TMPDIR/gh"
  echo OPEN > "$BATS_TEST_TMPDIR/state"
  echo '[]' > "$BATS_TEST_TMPDIR/threads"
  echo SUCCESS > "$BATS_TEST_TMPDIR/rollup"
  echo MERGEABLE > "$BATS_TEST_TMPDIR/mergeable"
  echo '[{"status":"COMPLETED","workflowRun":{"id":1}}]' > "$BATS_TEST_TMPDIR/suites"
  export WORK_ISSUES_WAIT=0
}

@test "next.sh starts the ready sub-issues in worktrees and lists the rest" {
  run --separate-stderr "$NEXT" 3
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "$(printf 'start\t10\tt10\t%s' "$trees/10")" ]
  [ "${lines[1]}" = "$(printf 'waiting\t11\tt11\t#10')" ]
  [ "${lines[2]}" = "$(printf 'dropped\t12\tt12\t#6')" ]
  [ "${lines[3]}" = "$(printf 'manual\t13\tt13\t')" ]
  [ "${lines[4]}" = "$(printf 'review\t14\tt14\tpr14')" ]
  [ "${lines[5]}" = "$(printf 'worker\t16\tt16\t')" ]
  [ "${#lines[@]}" -eq 6 ]
  ! grep -q 'issues/16/dependencies' "$CALLS" || false
  [ "$(git -C "$trees/10" rev-parse --abbrev-ref HEAD)" = issue-10 ]
  [ -e "$trees/10/.agents/skills/x" ] && [ -z "$(git -C "$trees/10" status --porcelain)" ]
  grep -q 'issue edit 10 --add-assignee @me' "$CALLS"
  [ "$(grep -c 'issue edit' "$CALLS")" -eq 1 ]
  [[ "$stderr" == "Launch one Agent"* ]]
  [[ "$stderr" == *"manual lines"* ]]
  [[ "$stderr" == *"next.sh 3 <number>"* ]]
}

@test "next.sh reports a worktree it added before as working, and starts a dropped one it is named" {
  "$NEXT" 3 2>/dev/null
  run --separate-stderr "$NEXT" 3 12
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "$(printf 'working\t10\tt10\t%s' "$trees/10")" ]
  [ "${lines[2]}" = "$(printf 'start\t12\tt12\t%s' "$trees/12")" ]
  [ "$(grep -c 'issue edit 10' "$CALLS")" -eq 1 ]
}

@test "next.sh says nothing can start, or that every sub-issue is closed" {
  run --separate-stderr "$NEXT" 5
  [ "$status" -eq 0 ]
  [ "$output" = "$(printf 'waiting\t11\tt11\t#10')" ]
  [[ "$stderr" == "Nothing can start now"* ]]
  run --separate-stderr "$NEXT" 4
  [ -z "$output" ]
  [[ "$stderr" == "Tell the user every sub-issue of #4 is closed."* ]]
  run "$NEXT"
  [ "$status" -eq 2 ]
  run "$NEXT" 3 x
  [ "$status" -eq 2 ]
}

@test "wait.sh says what holds a PR up" {
  echo '[{"isResolved":false,"isOutdated":false}]' > "$BATS_TEST_TMPDIR/threads"
  run --separate-stderr "$WAIT" 3 7
  [ "$status" -eq 0 ]
  [ "$output" = threads ]
  [[ "$stderr" == *"cd $trees/10 && <command>"* ]]
  [[ "$stderr" == *"wait.sh 3 pr7"* ]]
}

@test "wait.sh says a failing check holds a PR up once every workflow run finished" {
  echo FAILURE > "$BATS_TEST_TMPDIR/rollup"
  echo '[{"status":"COMPLETED","workflowRun":{"id":1}},{"status":"QUEUED","workflowRun":null}]' > "$BATS_TEST_TMPDIR/suites"
  run --separate-stderr "$WAIT" 3 7
  [ "$status" -eq 0 ]
  [ "$output" = failing ]
}

@test "wait.sh keeps waiting while a workflow run on the head commit is still going" {
  echo FAILURE > "$BATS_TEST_TMPDIR/rollup"
  echo '[{"isResolved":false,"isOutdated":false}]' > "$BATS_TEST_TMPDIR/threads"
  echo '[{"status":"IN_PROGRESS","workflowRun":{"id":1}}]' > "$BATS_TEST_TMPDIR/suites"
  touch "$BATS_TEST_TMPDIR/merge-next"
  run --separate-stderr "$WAIT" 3 7
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [[ "$stderr" == "Stop the agent that opened pr7"* ]]
}

@test "wait.sh waits on threads while the head commit has no workflow run yet" {
  echo '[{"isResolved":false,"isOutdated":false}]' > "$BATS_TEST_TMPDIR/threads"
  echo '[]' > "$BATS_TEST_TMPDIR/suites"
  touch "$BATS_TEST_TMPDIR/merge-next"
  WORK_ISSUES_SETTLE=60 run --separate-stderr "$WAIT" 3 7
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "wait.sh says threads hold a PR up once a commit with no workflow run has settled" {
  echo '[{"isResolved":false,"isOutdated":false}]' > "$BATS_TEST_TMPDIR/threads"
  echo '[]' > "$BATS_TEST_TMPDIR/suites"
  WORK_ISSUES_SETTLE=0 run --separate-stderr "$WAIT" 3 7
  [ "$status" -eq 0 ]
  [ "$output" = threads ]
}

@test "wait.sh says a conflict holds a PR up while a workflow run is going" {
  echo '[{"status":"IN_PROGRESS","workflowRun":{"id":1}}]' > "$BATS_TEST_TMPDIR/suites"
  echo CONFLICTING > "$BATS_TEST_TMPDIR/mergeable"
  run --separate-stderr "$WAIT" 3 7
  [ "$status" -eq 0 ]
  [ "$output" = conflict ]
}

@test "wait.sh removes the issue's worktree and branch once the PR merges" {
  "$NEXT" 3 2>/dev/null
  echo MERGED > "$BATS_TEST_TMPDIR/state"
  run --separate-stderr "$WAIT" 3 7
  [ "$status" -eq 0 ]
  [ ! -e "$trees" ]
  ! git show-ref --verify --quiet refs/heads/issue-10 || false
  [[ "$stderr" == "Stop the agent that opened pr7"*"next.sh 3"* ]]
}

@test "wait.sh keeps a merged issue's worktree that holds changes" {
  "$NEXT" 3 2>/dev/null
  echo x > "$trees/10/new"
  echo MERGED > "$BATS_TEST_TMPDIR/state"
  run --separate-stderr "$WAIT" 3 7
  [ "$status" -eq 0 ]
  [ -d "$trees/10" ]
  [[ "$stderr" == *"is kept"* ]]
}

@test "pr.sh comments what is unimplemented on the sibling leftover issue, or says to return it" {
  "$NEXT" 3 2>/dev/null
  cd "$trees/10"
  run --separate-stderr "$BATS_TEST_DIRNAME/pr.sh" 10 t b "left x"
  [ "$status" -eq 0 ]
  [ "$output" = pr9 ]
  grep -qx 'gh issue comment 20 --body #10 の要求のうち、pr9 で実装しなかったもの。' "$CALLS"
  : > "$CALLS"
  for n in 11 20; do
    run --separate-stderr "$BATS_TEST_DIRNAME/pr.sh" "$n" t b "left x"
    [ "$status" -eq 0 ]
    [[ "$stderr" == *"leaves unimplemented"* ]]
  done
  run --separate-stderr "$BATS_TEST_DIRNAME/pr.sh" 10 t b
  [ "$status" -eq 0 ]
  ! grep -q 'issue comment' "$CALLS" || false
}

@test "settle.sh comments, closes the issue and removes its worktree" {
  "$NEXT" 3 2>/dev/null
  cd "$trees/10"
  run --separate-stderr "$BATS_TEST_DIRNAME/settle.sh" 10 "resolved"
  [ "$status" -eq 0 ]
  grep -q 'issue comment 10 --body resolved' "$CALLS"
  grep -q 'issue close 10 --reason completed' "$CALLS"
  [ ! -e "$trees" ]
  ! git show-ref --verify --quiet refs/heads/issue-10 || false
}

@test "next.sh closes an uncommented leftover issue once its blockers closed, and starts one with a comment" {
  run --separate-stderr "$NEXT" 8
  [ "$status" -eq 0 ]
  [ "$output" = "$(printf 'closed\t21\t残り作業\t')" ]
  grep -q 'issue close 21 --reason completed' "$CALLS"
  [[ "$stderr" == "Tell the user every sub-issue of #8 is closed."* ]]
  run --separate-stderr "$NEXT" 9
  [ "${lines[0]}" = "$(printf 'start\t22\t残り作業\t%s' "$trees/22")" ]
  [ "${lines[1]}" = "$(printf 'start\t23\tplain\t%s' "$trees/23")" ]
  [ "${lines[2]}" = "$(printf 'waiting\t24\t残り作業\tno blocker set')" ]
  [ "$(grep -c 'issue close' "$CALLS")" -eq 1 ]
}

@test "issue.sh prints the issue and the comments of bots and the repo's own people" {
  run "$BATS_TEST_DIRNAME/issue.sh" 22
  [ "$status" -eq 0 ]
  [[ "$output" == *"# 残り作業"*B*kept*botted* ]]
  [[ "$output" != *stranger* ]]
}
