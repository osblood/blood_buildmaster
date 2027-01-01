#!/usr/bin/env bash
# The own node of the running service, asked by a second node in the command line: who is not on the list, who may read, who may do all.
# First: make run, and hbuildmaster node on. It takes the key of the command line here off the list again.
set -euo pipefail
bin=${PATH_BIN:-$HOME/hero/bin}/hbuildmaster
fail() { echo "WRONG: $*" >&2; exit 1; }
key=$("$bin" node | sed -n 's/^key: //p')
[ -n "$key" ] || { echo "SKIPPED: its own node is off"; exit 0; }
me=$("$bin" node client)
! "$bin" node | grep -q "$me" || fail "the key of the command line is on the list already: take it off first"
trap '"$bin" node deny "$me" >/dev/null' EXIT
far() { timeout 40 "$bin" at "$key" "$@" 2>&1; }
echo "- who is not on the list hears nothing"
! out=$(far builds) || fail "a stranger got: $out"
grep -q "no answer in time" <<<"$out" || fail "$out"
echo "- who may read gets the same as here"
"$bin" node allow "$me" test_node >/dev/null
[ "$(far tags)" = "$("$bin" tags)" ] || fail "other tags"
echo "- and may not change anything"
! out=$(far tag test_node/nothing test) || fail "a reader changed something"
grep -q "only for an admin" <<<"$out" || fail "$out"
echo "- an admin may"
"$bin" node allow-admin "$me" test_node >/dev/null
out=$(far cancel zzzz) && fail "a build that is not there was cancelled" || ! grep -q "only for an admin" <<<"$out" || fail "$out"
echo "- who is taken off is out at once"
"$bin" node deny "$me" >/dev/null
! far builds >/dev/null || fail "it still answers"
echo "all good"
