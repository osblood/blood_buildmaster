#!/usr/bin/env bash
# The installed program as a real service, under hero_proc and with the real hero_router. First: make run.
# It builds a small Blood repository and a book for real. With a builder on the list it also makes a Rust
# build, and with BLOOD_BUILDMASTER_TRIAL_HERO set it tries a program in a container. What it made is removed again.
set -euo pipefail
name=blood_buildmaster
bin=${PATH_BIN:-$HOME/hero/bin}/$name
socket=${PATH_SOCKETS:-$HOME/hero/var/sockets}/local/$name/rpc_bin.sock
BLOOD=${BLOOD_REPO:-blood_code/blood_publisher}
BOOK=${BOOK:-lhumina_code/hero_lib docs/hero_lib_manual}
RUST=${RUST_REPO:-lhumina_code/hero_proxy}
sids=()
fail() { echo "WRONG: $*" >&2; exit 1; }
code() { local c=0; "$bin" "$@" >/dev/null 2>&1 || c=$?; echo $c; }
start() { "$bin" build "$@" --force | cut -d' ' -f1; }
state() { "$bin" show "$1" | head -1 | awk '{print $2}'; }
clean() { for s in "${sids[@]}"; do "$bin" cancel "$s" >/dev/null 2>&1 || true; "$bin" remove "$s" >/dev/null 2>&1 || true; done; }
trap clean EXIT

[ "$(code --status)" = 0 ] || fail "it does not run: make run"
[ "$(code --nonsense)" = 2 ] || fail "a wrong command is not 2"
[ "$(code build blood_code/x --kind book)" = 1 ] || fail "a book without a folder was taken"
[ "$(code build 'a/b;c')" = 1 ] || fail "a strange name was taken"

echo "- one that does not exist"
s=$(start blood_code/test_not_there); sids+=("$s")
[ "$(code log "$s")" = 1 ] && [ "$(state "$s")" = failed ] || fail "$s did not fail"

echo "- cancel"
s=$(start "$BLOOD"); sids+=("$s")
for _ in $(seq 100); do [ "$(state "$s")" = running ] && break; sleep 0.1; done
"$bin" cancel "$s" >/dev/null
[ "$(state "$s")" = cancelled ] || fail "$s was not cancelled"

echo "- a stop in the middle, and Blood"
s=$(start "$BLOOD"); sids+=("$s"); blood=$s
for _ in $(seq 100); do [ "$(state "$s")" = running ] && break; sleep 0.1; done
sleep 1
"$bin" --stop >/dev/null
[ ! -e "$socket" ] || fail "a stopped server left its socket"
[ "$(code --status)" = 3 ] || fail "--status of a stopped service is not 3"
"$bin" --start >/dev/null
[ "$(code log "$s")" = 0 ] || fail "$s: $("$bin" show "$s")"
"$bin" show "$s" | grep -q "${BLOOD#*/}  linux-x86_64" || fail "$s left no program"

echo "- a book"
s=$(start "${BOOK% *}" --path "${BOOK#* }"); sids+=("$s")
[ "$(code log "$s")" = 0 ] || fail "$s: $("$bin" show "$s")"
"$bin" show "$s" | grep -q book.pdf || fail "$s left no pdf"

if "$bin" builders | grep -q free; then
    echo "- Rust, on a builder"
    s=$(start "$RUST" --kind rust); sids+=("$s")
    [ "$(code log "$s")" = 0 ] || fail "$s: $("$bin" show "$s")"
    "$bin" show "$s" | grep -q 'drop ' || fail "$s left no program"
else echo "- Rust: SKIPPED, no builder answers"; fi

if [ -n "$(lab secrets get BLOOD_BUILDMASTER_TRIAL_HERO 2>/dev/null || true)" ]; then
    echo "- a trial in a container"
    "$bin" try "$blood" "/build/${BLOOD#*/} --info" >/dev/null || fail "the trial of $blood"
    [ "$(code try "$blood" 'exit 7')" = 1 ] || fail "a trial that fails is not 1"
else echo "- a trial: SKIPPED, BLOOD_BUILDMASTER_TRIAL_HERO is not set"; fi
echo "all good"
