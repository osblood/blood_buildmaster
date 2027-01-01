# What a Blood build runs in: Blood, a C compiler and the libraries for windows, for a user without rights.
# `make image` builds it, with the scripts of blood_lib beside it: the Blood that blood_lib names, and the one before it
# while repositories still move (BLOOD_BEFORE). `blood` takes the version a repository names in its workspace.blood.
# poppler-utils: the tests of blood_office draw the pages of a PDF with it.
# The window parts of the one before are in ~/.local/blood-ui-<version>.
FROM ubuntu:24.04
RUN apt-get update -q && apt-get install -qy --no-install-recommends \
      ca-certificates curl git make python3 xz-utils unzip clang gcc libc6-dev libssl-dev fontconfig fonts-dejavu-core xkb-data poppler-utils \
 && useradd --uid 10001 --create-home build && mkdir /work && chown build /work
USER build
ENV HOME=/home/build USER=build LANG=C.UTF-8
COPY scripts /opt/blood_lib/scripts
COPY install_blood.sh /opt/install_blood.sh
RUN /opt/install_blood.sh
# Cargo, only to move the lock files of Rust repositories.
ARG RUST_VERSION=1.99
RUN curl -fsSL https://sh.rustup.rs | sh -s -- -y -q --no-modify-path --profile minimal --default-toolchain "$RUST_VERSION" && /home/build/.cargo/bin/cargo --version
WORKDIR /work
