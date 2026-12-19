#!/usr/bin/env bash
# Offline tests for crew: a fake claude CLI (tests/fake-claude) stands in for Claude Code, so nothing signs in and
# no tokens are used. Run: tests/run.sh   (uses a throwaway folder from mktemp; set TMPDIR to choose where)
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(dirname "$HERE")"
CREW="$ROOT/skills/claude-crew/bin/crew"
T=$(mktemp -d "${TMPDIR:-/tmp}/crew-test.XXXXXX")
export CREW_HOME="$T/crew" CREW_CLAUDE_BIN="$HERE/fake-claude" CREW_MAIN_DIR="$T/main" FAKE_MAIN_DIR="$T/main" CREW_WATCH_SECONDS=1
mkdir -p "$T/main" "$T/project"; echo "Global rule: be kind." > "$T/main/CLAUDE.md"
echo '{"loggedIn": true, "email": "main@example.com"}' > "$T/main/fake-auth.json"
pass=0; fail=0
check() { local name="$1"; shift; if "$@" >/dev/null 2>&1; then pass=$((pass+1)); echo "ok   $name"; else fail=$((fail+1)); echo "FAIL $name"; fi; }
has() { echo "$1" | grep -q -- "$2"; }
cfg() { cat "$CREW_HOME/accounts/$1/config_dir"; }

check "doctor is ready" bash -c "'$CREW' doctor | grep -q ready"
check "add with no name makes worker1" bash -c "'$CREW' add | grep -q \"added 'worker1'\""
check "the next is worker2" bash -c "'$CREW' add | grep -q \"added 'worker2'\""
check "add a named account" bash -c "'$CREW' add reviewer | grep -q \"added 'reviewer'\""
check "reserved names are refused" bash -c "! '$CREW' add main"
check "bad names are refused" bash -c "! '$CREW' add 'Bad Name'"
check "global CLAUDE.md copied on add" cmp -s "$T/main/CLAUDE.md" "$(cfg worker1)/CLAUDE.md"
out=$("$CREW" list); check "list shows NO login before sign-in" has "$out" "worker1 *NO"
"$CREW" login worker1 --email a@example.com >/dev/null; "$CREW" login worker2 --email b@example.com >/dev/null
out=$("$CREW" list); check "list shows the signed-in email" has "$out" "a@example.com"
check "rename worker2 to builder" bash -c "'$CREW' rename worker2 builder | grep -q renamed"
out=$("$CREW" list); check "renamed account listed" has "$out" "^builder"
check "old name gone" bash -c "! '$CREW' list | grep -q '^worker2 '"
out=$("$CREW" usage worker1); check "usage without a reading says so" has "$out" "no reading yet"
echo 0.6 > "$(cfg worker1)/fake-weekly"; echo 0.2 > "$(cfg builder)/fake-weekly"
out=$("$CREW" usage --probe); check "probe gives weekly readings" has "$out" "builder *seven_day *20% used"
out=$("$CREW" chat worker1 "hello there"); check "chat replies by name" has "$out" "^\[worker1\] turn 1: hello there"
out=$("$CREW" chat worker1 "and again"); check "chat keeps the conversation" has "$out" "turn 2: and again"
out=$("$CREW" chat worker1 --new "fresh start"); check "chat --new starts over" has "$out" "turn 1: fresh start"
check "chat refuses a signed-out account" bash -c "! '$CREW' chat reviewer 'hi'"
out=$("$CREW" chat auto "who has room"); check "chat auto picks the most weekly room" has "$out" "^\[builder\]"

printf 'Do the test task.\n' > "$T/prompt.md"
out=$("$CREW" job start j1 "$T/project" "$T/prompt.md"); check "job start auto-picks builder" has "$out" "running detached on builder"
check "the job got the contract" grep -q "contract.md" "$CREW_HOME/jobs/j1.prompt.md"
out=$("$CREW" job watch j1); check "watch wakes on the job's outbox message" has "$out" "hello from j1"
sleep 2; out=$("$CREW" job status j1); check "status shows the finished run" has "$out" "exit 0"
"$CREW" job resume j1 -m "one more thing" >/dev/null; sleep 3
check "resume continues the same session" grep -q "turn 2: one more thing" "$CREW_HOME/jobs/j1.run.out"
FAKE_SLEEP=30 "$CREW" job start j2 "$T/project" "$T/prompt.md" --account worker1 >/dev/null
out=$("$CREW" job status j2); check "a long job shows RUNNING" has "$out" "RUNNING"
check "resume refuses a running job" bash -c "! '$CREW' job resume j2 -m hi"
"$CREW" job stop j2 >/dev/null; sleep 1
out=$("$CREW" job status j2); check "stop ends it" bash -c "! echo '$out' | grep -q RUNNING"
echo "Your run ended; reply and finish." > "$T/carry.md"; sleep 2 & sp=$!
"$CREW" job wait j1 "$T/carry.md" $sp >/dev/null; sleep 3
check "wait resumes the job when its run ends" grep -q "turn 3: Your run ended" "$CREW_HOME/jobs/j1.run.out"
check "move the job to worker1" bash -c "'$CREW' job move j1 worker1 | grep -q moved"
"$CREW" job resume j1 -m "after the move" >/dev/null; sleep 3
check "the moved job resumes on the new account" grep -q "turn 4: after the move" "$CREW_HOME/jobs/j1.run.out"

echo "Global rule: be kind, and brief." > "$T/main/CLAUDE.md"
"$CREW" sync-rules >/dev/null 2>&1; check "sync-rules updates the accounts" cmp -s "$T/main/CLAUDE.md" "$(cfg builder)/CLAUDE.md"
check "sync-rules keeps a backup" bash -c "ls '$(cfg builder)'/CLAUDE.md.before-crew-sync-* >/dev/null"
mkdir -p "$T/elsewhere"; "$CREW" add adopted --config-dir "$T/elsewhere" >/dev/null 2>&1
check "purge refuses a folder crew did not make" bash -c "! '$CREW' remove adopted --purge"
check "plain remove keeps the folder" bash -c "'$CREW' remove adopted >/dev/null && [ -d '$T/elsewhere' ]"
check "purge deletes a crew-made account" bash -c "'$CREW' remove reviewer --purge >/dev/null && ! '$CREW' list | grep -q '^reviewer'"
check "bash 3.2 (macOS /bin/bash) runs it" bash -c "/bin/bash '$CREW' list >/dev/null"

echo; echo "$pass passed, $fail failed"
for j in j1 j2; do [ -f "$CREW_HOME/jobs/$j.pid" ] && kill "$(cat "$CREW_HOME/jobs/$j.pid")" 2>/dev/null; done
rm -rf -- "${T:?}"
[ "$fail" = 0 ]
