# What a Blood build runs in: Blood, a C compiler and the libraries for windows, for a user without rights.
# `make image` builds it, with the scripts of blood_lib beside it: the version of Blood is that of blood_lib, and beside it
# the one of BLOOD_NEXT, while the repositories move from the one to the other. `blood` takes the version a repository
# names in its workspace.blood. The window parts of the second are in ~/.local/blood-ui-<version>.
FROM ubuntu:24.04
RUN apt-get update -q && apt-get install -qy --no-install-recommends \
      ca-certificates curl git make python3 xz-utils unzip clang gcc libc6-dev libssl-dev fontconfig fonts-dejavu-core xkb-data \
 && useradd --uid 10001 --create-home build && mkdir /work && chown build /work
USER build
ENV HOME=/home/build USER=build LANG=C.UTF-8
COPY scripts /opt/blood_lib/scripts
RUN . /opt/blood_lib/scripts/versions.sh && mkdir -p /home/build/none \
 && printf 'Workspace {\n    toolchain: "%s"\n    members: ["lib/ui_debug"]\n}\n' "$BLOOD_VERSION" > /home/build/none/workspace.blood \
 && /opt/blood_lib/scripts/setup.sh /home/build/none quiet && rm -rf /home/build/none /home/build/.cache \
 && /home/build/.local/blood/blood --version
ARG BLOOD_NEXT=
ARG BLOOD_NEXT_INSTALLER=
RUN [ -z "$BLOOD_NEXT" ] || { mkdir -p /home/build/next/repo && cp -r /opt/blood_lib/scripts /home/build/next/ \
 && sed -i "s/^BLOOD_VERSION=.*/BLOOD_VERSION=$BLOOD_NEXT/; s/^BLOOD_INSTALLER=.*/BLOOD_INSTALLER=$BLOOD_NEXT_INSTALLER/" /home/build/next/scripts/versions.sh \
 && printf 'Workspace {\n    toolchain: "%s"\n    members: ["lib/ui_debug"]\n}\n' "$BLOOD_NEXT" > /home/build/next/repo/workspace.blood \
 && cd /home/build/next/repo && BLOOD_UI_HOME=/home/build/.local/blood-ui-$BLOOD_NEXT ../scripts/setup.sh . quiet \
 && cd / && rm -rf /home/build/next /home/build/.cache && /home/build/.local/blood/blood --version; }
# Cargo, only to move the lock files of Rust repositories.
ARG RUST_VERSION=1.99
RUN curl -fsSL https://sh.rustup.rs | sh -s -- -y -q --no-modify-path --profile minimal --default-toolchain "$RUST_VERSION" && /home/build/.cargo/bin/cargo --version
WORKDIR /work
