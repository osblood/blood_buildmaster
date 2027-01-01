#!/usr/bin/env bash
# The installed program as a real service, under hero_proc and with the real hero_router. First: make run.
# It has a small Blood repository and a Rust one built by a builder, so one must be on the list, and makes a book here; with BLOOD_BUILDMASTER_TRIAL_HERO set it tries a program in a container. What it made is removed again.
set -euo pipefail
name=blood_buildmaster
bin=${PATH_BIN:-$HOME/hero/bin}/hbuildmaster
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

# With an image, builds run in containers: then look at one from inside.
image=$(lab secrets get BLOOD_BUILDMASTER_BUILD_IMAGE 2>/dev/null || true)
box() { docker ps -a --format '{{.Names}}' | grep -x "blood_buildmaster_build_$1" || true; }
echo "- cancel${image:+, in a container}"
s=$(start "${BOOK% *}" --path "${BOOK#* }"); sids+=("$s")
for _ in $(seq 100); do [ "$(state "$s")" = running ] && break; sleep 0.1; done
if [ -n "$image" ]; then
    for _ in $(seq 300); do [ -n "$(box "$s")" ] && docker exec "blood_buildmaster_build_$s" true 2>/dev/null && break; sleep 0.1; done
    in_box() { docker exec "blood_buildmaster_build_$s" sh -c "$1" 2>/dev/null; }
    [ "$(in_box 'id -u')" = 10001 ] || fail "a build is not the user without rights"
    in_box "ls '$HOME/hero' || ls /root || ls /var/run/docker.sock || env | grep TOKEN" && fail "a build sees more than it should"
    in_box 'rm -f /log || ln -sf /etc/passwd /log' && fail "a build can put something else in the place of its log"
fi
"$bin" cancel "$s" >/dev/null
[ "$(state "$s")" = cancelled ] || fail "$s was not cancelled"
[ -z "$image" ] || [ -z "$(box "$s")" ] || fail "the container of $s is still there"

"$bin" builders | grep -q free || fail "no builder answers: builder-add"
echo "- a stop in the middle: of Blood and Rust on a builder, and of a book here"
s=$(start "$BLOOD" --kind blood); sids+=("$s"); blood=$s
s=$(start "$RUST" --kind rust); sids+=("$s"); rust=$s
s=$(start "${BOOK% *}" --path "${BOOK#* }"); sids+=("$s"); book=$s
for s in "$blood" "$rust" "$book"; do for _ in $(seq 300); do [ "$(state "$s")" = running ] && break; sleep 0.1; done; done
sleep 1
"$bin" --stop >/dev/null
[ ! -e "$socket" ] || fail "a stopped server left its socket"
[ "$(code --status)" = 3 ] || fail "--status of a stopped service is not 3"
"$bin" --start >/dev/null
for s in "$blood" "$rust" "$book"; do [ "$(code log "$s")" = 0 ] || fail "$s: $("$bin" show "$s")"; done
[ "$("$bin" show "$blood" | head -1 | grep -c '  local')" = 0 ] || fail "$blood was built here, not on a builder"
program=$("$bin" show "$blood" | awk '$2 == "linux-x86_64" {print $1; exit}')
[ -n "$program" ] || fail "$blood left no program"
"$bin" show "$rust" | grep -q 'drop ' || fail "$rust left no program"
"$bin" show "$book" | grep -q book.pdf || fail "$book left no pdf"

echo "- a program by its hash, and a build that somebody needs"
address=${BLOOD_BUILDMASTER_ADDRESS:-https://builds.twin.tf}
echo "- a repository is opened by name, and closed again"
"$bin" open blood_code/test_opened | grep -qx blood_code/test_opened || fail "it was not opened"
[ "$("$bin" open blood_code/test_opened | grep -cx blood_code/test_opened)" = 1 ] || fail "it stands there twice"
[ "$(code open blood_code)" = 1 ] || fail "a whole account was opened"
"$bin" close blood_code/test_opened >/dev/null
"$bin" open | grep -q test_opened && fail "it was not closed"
# What is private and not opened is not there for a stranger, and what is opened is.
"$bin" programs development | awk '$3 == "linux-x86_64"' | while read -r p _ _ _ _ _ repo rest; do
    c=$(curl -s -o /dev/null -w '%{http_code}' -I "$address/$repo/development/linux-x86_64/$p")
    case "$rest" in *"not for everybody"*) [ "$c" = 404 ] || fail "a stranger gets $p: $c" ;; *) [ "$c" = 200 ] || fail "nobody gets $p: $c" ;; esac
done

sums=$(curl -fsS "$address/latest/development/linux-x86_64/SHA256SUMS")
read -r sha file <<< "$sums"
curl -fsS "$address/sha256/$sha" | sha256sum | grep -q "^$sha " || fail "$file did not come by its hash"
curl -fsS "$address/sha256/$sha.zst" | zstd -dc | sha256sum | grep -q "^$sha " || fail "$file did not come packed by its hash"
none=$(printf '0%.0s' $(seq 64))
[ "$(curl -s -o /dev/null -w '%{http_code}' "$address/sha256/$none")" = 404 ] || fail "a hash that nobody has is not 404"
[ "$(code keep "$none" test_ledger/x)" = 1 ] || fail "a hash that nobody has was kept"
kept=$("$bin" keep "$sha" test_ledger/x | awk '{print $1}')
[ "$("$bin" keep "$sha" test_ledger/x | awk '{print $1}')" = "$kept" ] || fail "the same again gave another row"
"$bin" kept | grep -q "$sha  test_ledger/x" || fail "it is not in the list of what is kept"
"$bin" unkeep "$kept" >/dev/null
if "$bin" kept | grep -q test_ledger/x; then fail "it is still kept"; fi

if [ -n "$(lab secrets get BLOOD_BUILDMASTER_TRIAL_HERO 2>/dev/null || true)" ]; then
    echo "- a trial in a container"
    "$bin" try "$blood" "/build/$program --info" >/dev/null || fail "the trial of $blood"
    [ "$(code try "$blood" 'exit 7')" = 1 ] || fail "a trial that fails is not 1"
else echo "- a trial: SKIPPED, BLOOD_BUILDMASTER_TRIAL_HERO is not set"; fi
echo "all good"
