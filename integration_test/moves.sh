#!/usr/bin/env bash
# Promotions and lock runs for real: with builds, tests and pushes, on a private repository `test_buildmaster_moves` of our
# own Forge account that is made here and deleted at the end. First: make run. For this time our FORGE_TOKEN is the one that pushes.
set -euo pipefail
name=blood_buildmaster
bin=${PATH_BIN:-$HOME/hero/bin}/$name
api=https://forge.ourworld.tf/api/v1
[ -z "$(lab secrets get BLOOD_BUILDMASTER_PUSH_TOKEN 2>/dev/null || true)" ] || { echo "SKIPPED: this service has a token to push with already, and this test would change it"; exit 0; }
forge() { local m=$1 u=$2; shift 2; printf 'header = "Authorization: token %s"\n' "$(lab secrets get FORGE_TOKEN)" | curl -sS -m 30 -K - -X "$m" -H 'Content-Type: application/json' "$api$u" "$@"; }
login=$(forge GET /user | jq -r .login); repo=$login/test_buildmaster_moves
fail() { echo "WRONG: $*" >&2; exit 1; }
w=$HOME/hero/var/$name/test_moves
clean() {
    forge DELETE "/repos/$repo" >/dev/null || true
    for s in TOKEN NAME EMAIL; do lab secrets delete "BLOOD_BUILDMASTER_PUSH_$s" >/dev/null 2>&1 || true; done
    # What still runs when the test stops halfway.
    if last promotions | grep -qE ' (queued|checking|running) '; then "$bin" promotion-cancel "$(last promotions | cut -d' ' -f1)" >/dev/null || true; fi
    if last lock-runs | grep -qE ' (queued|running) '; then "$bin" lock-cancel "$(last lock-runs | cut -d' ' -f1)" >/dev/null || true; fi
    for s in $("$bin" builds "$repo" | cut -d' ' -f1); do "$bin" cancel "$s" >/dev/null || true; "$bin" remove "$s" >/dev/null || true; done
    rm -rf "$w" "$HOME/hero/var/$name/copies/${login}__test_buildmaster_moves"
}
g() { git -C "$w" -c user.name=test -c user.email=test@localhost -c credential.helper= -c 'credential.helper=!f() { echo username=x; echo "password=$(lab secrets get FORGE_TOKEN)"; }; f' "$@"; }
head_of() { g ls-remote origin "refs/heads/$1" | cut -f1; }
last() { "$bin" "$1" | head -1; }
# wait_for promotions|lock-runs: until the newest has ended; its state
wait_for() { local i s; for i in $(seq 600); do s=$(last "$1" | awk '{print $2}'); case $s in done|failed|cancelled) echo "$s"; return;; esac; sleep 1; done; echo late; }
code() { local c=0; "$@" >/dev/null 2>&1 || c=$?; echo $c; }

[ "$(code "$bin" promote development integration "$repo")" = 1 ] || fail "a promotion without a token was taken"
[ "$(forge GET "/repos/$repo" | jq -r '.full_name // empty')" = "" ] || fail "$repo is there already: look at it, and delete it by hand"
trap clean EXIT
forge POST /user/repos -d '{"name":"test_buildmaster_moves","private":true,"default_branch":"development"}' | jq -e .id >/dev/null || fail "no repository"
# A real small program, with libraries that are one commit behind.
rm -rf "$w"; mkdir -p "$w"
git -C "$HOME/hero/code/blood_publisher" archive development | tar -x -C "$w"
old=$(git -C "$HOME/hero/code/blood_lib" rev-parse 'origin/development~1'); new=$(git -C "$HOME/hero/code/blood_lib" rev-parse origin/development)
echo "$old" > "$w/lib.rev"
g init -q -b development; g remote add origin "https://forge.ourworld.tf/$repo.git"; g add -A; g commit -qm one; g push -q origin development
lab secrets get FORGE_TOKEN | tr -d '\n' | lab secrets set BLOOD_BUILDMASTER_PUSH_TOKEN >/dev/null
printf %s "$login" | lab secrets set BLOOD_BUILDMASTER_PUSH_NAME >/dev/null
printf %s test@localhost | lab secrets set BLOOD_BUILDMASTER_PUSH_EMAIL >/dev/null
[ "$(code "$bin" push-setup)" = 0 ] || fail "not ready to push"
one=$(head_of development)

echo "- a look pushes nothing"
"$bin" promote development integration "$repo" --dry-run >/dev/null
[ "$(wait_for promotions)" = done ] && [ -z "$(head_of integration)" ] || fail "$(last promotions)"

echo "- locks: built, tested and pushed"
"$bin" locks "$repo" >/dev/null
[ "$(wait_for lock-runs)" = done ] || fail "$(last lock-runs)"
g fetch -q; two=$(head_of development)
[ "$two" != "$one" ] && [ "$(g show "$two:lib.rev")" = "$new" ] && [ "$(g rev-parse "$two^")" = "$one" ] || fail "development did not get the new lib.rev on top"
g cat-file commit "$two" | grep -q 'BEGIN SSH SIGNATURE' || fail "the commit is not signed"
"$bin" locks "$repo" >/dev/null; [ "$(wait_for lock-runs)" = done ] && [ "$(head_of development)" = "$two" ] || fail "a second run made another commit"

echo "- a promotion makes integration"
"$bin" promote development integration "$repo" >/dev/null
[ "$(wait_for promotions)" = done ] && [ "$(head_of integration)" = "$two" ] || fail "$(last promotions)"
[ "$("$bin" builds "$repo" | grep -c done)" -ge 2 ] || fail "it was not built"

echo "- a red build moves nothing"
f=$(cd "$w"; ls server/*.blood | head -1); g checkout -q -B development "$two"
echo 'pub fn broken() -> u8 { "no" }' >> "$w/$f"; g commit -qam broken; g push -q origin development
"$bin" promote development integration "$repo" >/dev/null
[ "$(wait_for promotions)" = failed ] && [ "$(head_of integration)" = "$two" ] || fail "a broken commit was let through: $(last promotions)"

echo "- a conflict is seen in the look"
g checkout -q -B integration "$two"; echo a > "$w/both"; g add both; g commit -qm a; g push -q origin integration; there=$(head_of integration)
g checkout -q -B development "$two"; echo b > "$w/both"; g add both; g commit -qm b; g push -qf origin development
"$bin" promote development integration "$repo" >/dev/null
[ "$(wait_for promotions)" = failed ] && last promotions | grep -q both && [ "$(head_of integration)" = "$there" ] || fail "a conflict: $(last promotions)"

echo "- cancel in the middle"
g checkout -q -B development "$there"; echo c > "$w/other"; g add other; g commit -qm c; g push -qf origin development
"$bin" promote development integration "$repo" >/dev/null
for _ in $(seq 100); do last promotions | grep -q running && break; sleep 0.2; done
"$bin" promotion-cancel "$(last promotions | cut -d' ' -f1)" >/dev/null
[ "$(wait_for promotions)" = cancelled ] && [ "$(head_of integration)" = "$there" ] || fail "$(last promotions)"

[ -z "$(g ls-remote origin 'refs/heads/*_gate')" ] || fail "a branch of the gate stayed on the Forge"
echo "all good"
