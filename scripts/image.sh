#!/usr/bin/env bash
# Builds the image that Blood builds run in, from container/Dockerfile and the scripts of blood_lib.
# With docker, or with podman where docker is not allowed. BLOOD_NEXT=<version> BLOOD_NEXT_INSTALLER=<sha256 of its
# tools/install/install.sh> puts a second version of Blood in it. Then: lab secrets set BLOOD_BUILDMASTER_BUILD_IMAGE <the name it says>
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
lib=${BLOOD_LIB:-$here/../blood_lib}
. "$lib/scripts/versions.sh"
rust=$(sed -n 's/^ARG RUST_VERSION=//p' "$here/container/Dockerfile")
next=${BLOOD_NEXT:-}
name=blood_build:$BLOOD_VERSION${next:+-$next}-ui$UI_VERSION-rust$rust-ssl
tool=docker; docker info > /dev/null 2>&1 || tool=podman
context=$here/target/image
rm -rf "$context"; mkdir -p "$context"
cp "$here/container/Dockerfile" "$context/"
cp -r "$lib/scripts" "$context/scripts"
"$tool" build -q -t "$name" --build-arg "BLOOD_NEXT=$next" --build-arg "BLOOD_NEXT_INSTALLER=${BLOOD_NEXT_INSTALLER:-}" "$context" >&2
echo "$name"
