# Overview and Capabilities

**Blood Buildmaster** (`blood_buildmaster`) is the Hero build-farm coordinator written in Blood. It accepts build requests for Blood apps, Rust binaries, and `hdocs` documentation books, dispatches compilation to your builders, `blood_builder` or `hero_builder`, keeps build logs and artifacts, verifies finished binaries in disposable containers, and manages branch promotions and dependency lock updates.

> **Part of Hero OS.** [Hero OS](https://bloodos.twin.tf/hero-os/) is all our apps together: one place to work for people and agents, on a machine that is yours. `hbuildmaster` is one of them.

All traffic travels over Hero's binary RPC socket (`rpc_bin.sock`) through `hero_router`—including calls to remote Heroes and builders. It can also have [a network node of its own](03_feature_guides/08_its_own_node.md), and then works without a router for both. The service exposes no HTTP server and no JSON API.

<!-- mdbooklet:image width="100%" align="center" caption="The Builds app in Hero Navigator (hnav) showing recent builds, branch and commit references, build kind, assigned builder, duration, and completion state." -->
![Builds overview in hnav](./img/01_builds_list.png)

## What Blood Buildmaster Builds

Blood Buildmaster inspects a repository automatically when you do not pass `--kind`, and routes each job to the right execution environment:

<!-- mdbooklet:avoid-break-start -->
| Target Type | Auto-Detection Rule | Where It Runs | Output Artifacts |
|---|---|---|---|
| **Blood app** | `workspace.blood` or `package.blood` at repo root | A builder, in a Linux x86\_64 container | Linux x86\_64 binaries (via drop pool + local copy) |
| **Rust app** | `Cargo.toml` at repo root | The builder with the most free slots | Cross-platform release binaries in drop pool + local copy |
| **Documentation book** | `--path <folder>` supplied (or `--kind book`) | Local buildmaster host via `hdocs` | `book.pdf` and `book.html` (ebook) |
<!-- mdbooklet:avoid-break-end -->

You can also run **test-only** jobs (`--test`) for any target type. A test job checks a book with `hdocs check` or runs a repository's test suite without publishing output files.

## The Smallest Set-up

**One build master and one builder on the same Hero are enough for Blood, Rust and books.** Set-up in seven steps: [One Master and One Builder](./03_feature_guides/02_builder_fleet_and_pool.md#one-master-and-one-builder).

## Core Capabilities

- **Automatic builds**: Every new commit on `development`, `integration` and `main` of the watched accounts is built and tested, without a webhook.
- **Downloads with `curl`**: The newest good programs of each branch are on one web address, with checksums and an installer. See [Automatic Builds and Downloads](./03_feature_guides/06_automatic_builds_and_downloads.md).
- **One-click and CLI builds**: Trigger a single repository build or build an entire tagged repository group (`core`, `platform`, `farm`, `office`, `ai`, and custom tags) from the `Builds` Navigator app or the `blood_buildmaster` CLI.
- **Automatic fleet scheduling**: Queries all enabled builders over `hero_router`, filters by platform and container capability, skips busy or low-disk builders, and places each job on the builder with the most free slots.
- **Crash-resilient execution**: Stopping or restarting `blood_buildmaster` loses no in-flight work. Local book builds restart cleanly on boot, while jobs running on remote builders keep executing and are re-attached automatically.
- **Isolated container trials**: Smoke-test finished artifacts inside a fresh `hero_system_sal` container (`/build` mounted read-only from the build's files) that is destroyed immediately after the script finishes.
- **Safe branch promotions**: Promote single repositories or tagged groups along `development` -> `integration` -> `main` in dependency order. Every promotion starts with a read-only dry-run check, makes a branch that is not there yet, takes along what a repository builds on when that lacks the branch, updates Hero dependency branches, builds and tests each signed commit on a temporary gate branch, and never force-pushes.
- **Automated dependency lock updates**: Check or update `Cargo.lock` Hero dependencies across a repository or tag group on `development`, `integration`, or `main`, either on demand or on a fixed interval (`BLOOD_BUILDMASTER_LOCKS_EVERY_MIN`).
- **Built-in observability**: Track 90-day build statistics (counts, failures, median and p95 queue wait and run durations per repository and per builder) and manage drop-pool membership directly from the service.

## Access Model and Scope

Reading build history, logs, builder health, tags, and statistics is open to every caller that `hero_router` permits. Starting, cancelling, or removing builds, changing builders or tags, running trials, promoting branches, updating lock files, and managing the drop pool all require **admin** privileges because builds execute repository code.

What the Rust `hero_build_master` does and this does not is in [Compared with hero_build_master](./03_feature_guides/07_compared_with_hero_build_master.md).
