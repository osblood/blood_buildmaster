# What a Blood build runs in: Blood, a C compiler and the libraries for windows, for a user without rights.
# `make image` builds it, with the scripts of blood_lib beside it, so the versions are those of blood_lib.
FROM ubuntu:24.04
RUN apt-get update -q && apt-get install -qy --no-install-recommends \
      ca-certificates curl git make python3 xz-utils unzip clang gcc libc6-dev fontconfig fonts-dejavu-core xkb-data \
 && useradd --uid 10001 --create-home build && mkdir /work && chown build /work
USER build
ENV HOME=/home/build USER=build LANG=C.UTF-8
COPY scripts /opt/blood_lib/scripts
RUN . /opt/blood_lib/scripts/versions.sh && mkdir -p /home/build/none \
 && printf 'Workspace {\n    toolchain: "%s"\n    members: ["lib/ui_debug"]\n}\n' "$BLOOD_VERSION" > /home/build/none/workspace.blood \
 && /opt/blood_lib/scripts/setup.sh /home/build/none quiet && rm -rf /home/build/none /home/build/.cache \
 && /home/build/.local/blood/blood --version
# Cargo, only to move the lock files of Rust repositories.
ARG RUST_VERSION=1.99
RUN curl -fsSL https://sh.rustup.rs | sh -s -- -y -q --no-modify-path --profile minimal --default-toolchain "$RUST_VERSION" && /home/build/.cargo/bin/cargo --version
WORKDIR /work
