#!/usr/bin/env bash
# Builds the image that Blood builds run in, from container/Dockerfile and the scripts of blood_lib.
# Run it as an account that may use docker. Then: lab secrets set BLOOD_BUILDMASTER_BUILD_IMAGE <the name it says>
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
lib=${BLOOD_LIB:-$here/../blood_lib}
. "$lib/scripts/versions.sh"
rust=$(sed -n 's/^ARG RUST_VERSION=//p' "$here/container/Dockerfile")
name=blood_build:$BLOOD_VERSION-ui$UI_VERSION-rust$rust
context=$here/target/image
rm -rf "$context"; mkdir -p "$context"
cp "$here/container/Dockerfile" "$context/"
cp -r "$lib/scripts" "$context/scripts"
docker build -q -t "$name" "$context" >&2
echo "$name"
