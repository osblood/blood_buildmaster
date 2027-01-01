# Architecture

Blood Buildmaster is a single-binary Hero service (`blood_buildmaster`, the app `hbuildmaster`) written in Blood. Its server binary embeds all OSchema definitions, the `Builds` Navigator happ (`services/blood_buildmaster/happs2/builds`), and the CLI client—so one executable provides the daemon, operator commands, and UI metadata with zero external HTTP stack. All traffic, also to remote Heroes and builders, goes over `rpc_bin.sock` through `hero_router`.

## Service Domains

The service is structured into ten OSchema domains backed by SQLite (`$PATH_VAR/blood_buildmaster/blood_buildmaster.sqlite`) and coordinated over `hero_router`:

```mindmap
# blood_buildmaster
- Execution
  - build
    - Queue and search builds
    - Stream logs and fetch files
  - builders
    - Register hero_builder nodes
    - Live capacity probes
  - trial
    - Disposable SAL container runs
- Releases
  - releases
    - Watched accounts and branches
    - Newest programs
  - vfs
    - Downloads for the proxy
- Release Automation
  - tags
    - Repository groups
    - Group build fan-out
  - promotion
    - Channel merges and gate builds
    - Signed non-forced pushes
  - locks
    - Cargo.lock Hero updates
    - Scheduled lock runs
- Operations
  - pool
    - Drop pool members and roles
    - Artifact copy tracking
  - stats
    - 90-day p50 and p95 metrics
    - Per-repo and per-builder rollups
```

<!-- mdbooklet:page-break -->

The chart below compares the API surface of each domain across its custom RPC methods and stored root objects:

```chart
type  = "bar"
title = "Blood Buildmaster RPC Methods and Root Objects per Domain"
x     = ["build", "builders", "tags", "promotion", "locks", "pool", "trial", "stats", "releases", "vfs"]

[[series]]
name = "RPC Methods"
data = [8, 2, 3, 4, 2, 4, 1, 1, 3, 20]

[[series]]
name = "Root Objects"
data = [1, 1, 1, 1, 1, 0, 1, 1, 2, 0]
```

## Runtime Workers and Concurrency

When `hbuildmaster --server` starts, it recovers any interrupted state, prunes statistics older than 90 days, and launches eight cooperative background tasks alongside the `rpc_bin.sock` listener:

<!-- mdbooklet:avoid-break-start -->
| Worker Task | Responsibility | Concurrency |
|---|---|---|
| `rpcbin` listener | Serves all 10 domains on `$PATH_SOCKETS/local/blood_buildmaster/rpc_bin.sock` | Concurrent sessions; write RPCs run inside SQLite write transactions |
| `disk` (`store.keep_on_disk`) | Persists SQLite store state cleanly to disk | Single background writer |
| `here` (`work_here(false)`) | Classifies `--kind auto` repositories by inspecting root files | 1 job at a time |
| `books` (`work_here(true)`) | Runs `hdocs check` / `hdocs build` for documentation books | 1 book at a time |
| `far` (`follow`) | Places Blood and Rust jobs on the builder with the most free slots, tails remote logs, and downloads finished artifacts from the drop pool | Tracks all active remote jobs concurrently |
| `trials` (`trial.work`) | Executes `try` scripts in disposable `hero_system_sal` containers | Sequential per trial queue |
| `watching` (`releases.watch`) | Asks the Forge every minute for new commits, and asks for their builds | 1 repository at a time |
| `cleaning` (`clean`) | Every hour: throws old builds away, here and in the pool, and brings lost files back | 1 at a time |
| `moves` (`move_things`) | Runs promotions, lock updates, and periodic scheduled lock checks | 1 move at a time (shared clean git copies) |
<!-- mdbooklet:avoid-break-end -->

## Storage and Disk Layout

All mutable state lives under `$PATH_VAR/blood_buildmaster` (default `~/hero/var/blood_buildmaster`):

<!-- mdbooklet:avoid-break-start -->
| Path | Contents |
|---|---|
| `blood_buildmaster.sqlite` | SQLite database holding all OSIS rows (`Build`, `Builder`, `RepoTags`, `Promotion`, `LockRun`, `Trial`, `BuildStat`) |
| `builds/<sid>/log` | Append-only UTF-8 build, promotion, or lock-run log (read in up to 256 KiB chunks) |
| `builds/<sid>/files/` | Downloaded build artifacts (`book.pdf`, `book.html`, compiled binaries), served in up to 512 KiB chunks |
| `builds/<sid>/packed/` | The same programs as zstd, `<name>.zst` |
| `copies/<owner>__<repo>/` | Clean git clones used by promotions and lock runs |
| `keys/push` & `keys/push.pub` | Auto-generated Ed25519 SSH key pair used to sign promotion and lock-update commits |
| `work/{books,programs}/` | Ephemeral build checkouts (or `~/hero/build/blood_buildmaster/` when containerized via `BLOOD_BUILDMASTER_BUILD_IMAGE`) |
<!-- mdbooklet:avoid-break-end -->

## Container Isolation and Security

Blood Buildmaster separates untrusted repository execution from host secrets:

- **No secrets in build environments**: Build processes receive a stripped environment (`HOME`, `USER`, `LANG`, `TERM`, `PATH_CODE`, minimal `PATH`). Neither `FORGE_TOKEN` nor `BLOOD_BUILDMASTER_PUSH_TOKEN` is placed in any command line, file, or environment variable; Git requests tokens on demand through a credential helper backed by `lab secrets get`.
- **Containerized execution**: Remote Blood builds run inside a non-privileged container (`uid 10001`, 8 cores, 12 GB RAM, no tokens, seeing only checkouts and log). On the Buildmaster host itself, setting `BLOOD_BUILDMASTER_BUILD_IMAGE` runs local steps inside fresh `hero_system_sal` containers—and **when running as `root`, container execution is mandatory**.
- **Symlink escape protection**: Before keeping any built artifact, Buildmaster resolves symlinks and verifies the real path stays strictly inside the build's own working directory.
- **Process-group cancellation**: Every local step executes in its own session (`setsid`) with a recorded PID file so cancelling a build or shutting down the service terminates the entire child process tree cleanly.
- **Who may read**: Build history, logs, builder health, tags and statistics are open to every caller that `hero_router` lets in.
- **Admin gate**: State-mutating RPCs (builds, builders, tags, trials, promotions, lock files and the drop pool) require an admin `hero_router` session, and worker-owned tables (`Build`, `BuildStat`, `Trial`, `Promotion`, `LockRun`) reject direct external writes (`status 4`, code `-32054`).

## Crash Recovery

Stopping `blood_buildmaster` mid-flight loses no work:

- **Local builds**: Interrupted local jobs are stopped cleanly on shutdown and automatically re-queued when the server restarts.
- **Remote builder jobs**: Compilations running on `hero_builder` nodes keep running while Buildmaster restarts; on startup, the `far` worker re-attaches to their `builder_job` IDs and resumes log streaming and artifact collection.
- **Promotions and lock runs**: Any previously pushed repositories stay pushed; interrupted runs record a clear recovery note so you can safely re-run them.
