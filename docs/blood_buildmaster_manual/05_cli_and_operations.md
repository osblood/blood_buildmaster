# CLI and Service Operations

Every capability of Blood Buildmaster is accessible through the `blood_buildmaster` command-line binary, which talks to the running daemon over `rpc_bin.sock` and never opens the SQLite database directly.

## Command-Line Reference

### Building and Inspecting Jobs

<!-- mdbooklet:avoid-break-start -->
| Command | Description |
|---|---|
| `blood_buildmaster build REPO [REF] [flags]` | Start a build for `owner/name` on `REF` (default `development`). Flags: `--kind blood\|rust\|book`, `--path FOLDER`, `--platform NAME`, `--test`, `--force`, `--wait` |
| `blood_buildmaster builds [REPO]` | List the newest builds, optionally filtered by repository |
| `blood_buildmaster show SID` | Display one build's metadata and list its stored files with checksums |
| `blood_buildmaster log SID` | Stream a build's log until completion (auto-reconnects across restarts) |
| `blood_buildmaster cancel SID` | Cancel a queued or running build |
| `blood_buildmaster remove SID` | Delete a finished build along with its log and stored files |
| `blood_buildmaster fetch SID NAME TO` | Download one artifact from a finished build to local path `TO` |
| `blood_buildmaster try SID SCRIPT [--image NAME]` | Run `SCRIPT` inside a disposable container (`ubuntu:24.04` default) with the build's files mounted at `/build` |
<!-- mdbooklet:avoid-break-end -->

### Builders, Tags, Promotions, Locks, Pool, and Stats

<!-- mdbooklet:avoid-break-start -->
| Command | Description |
|---|---|
| `blood_buildmaster builders` | Probe all enabled builders and report live slots, RAM, disk, and version |
| `blood_buildmaster builder-add NAME KEY` | Register a builder (`KEY` = 64-hex router key or `local`) |
| `blood_buildmaster builder-remove NAME` | Remove a builder from the scheduling list |
| `blood_buildmaster tags` | List all repository tags and their member repositories |
| `blood_buildmaster tag REPO TAG,TAG` | Set comma-separated tags for `REPO` (use `-` to remove all tags) |
| `blood_buildmaster tags-defaults` | Load the default Hero tag groups without removing custom tags |
| `blood_buildmaster tag-build TAG [REF] [--test] [--force]` | Trigger builds for all repositories carrying `TAG` |
| `blood_buildmaster promote FROM TO REPO.. [--tag TAG] [--dry-run]` | Promote repositories along `development` -> `integration` -> `main` |
| `blood_buildmaster promotions` | List recent promotions |
| `blood_buildmaster promotion SID` | Inspect one promotion and its per-repository steps (`promotion-log SID`, `promotion-cancel SID`) |
| `blood_buildmaster push-setup` | Check Forge push readiness and print the Ed25519 commit-signing public key |
| `blood_buildmaster locks REPO.. [--tag TAG] [--branch NAME] [--dry-run]` | Check or update `Cargo.lock` Hero dependencies |
| `blood_buildmaster lock-runs` | List recent lock runs (`lock-run SID`, `lock-cancel SID`) |
| `blood_buildmaster pool [NAME]` | Show drop pool replication settings and members (default `hero_builds`) |
| `blood_buildmaster pool-member KEY ROLES LABEL` | Set member roles (`admin,writer,stores` or `none`) in the drop pool |
| `blood_buildmaster pool-files [NAME]` | List build artifacts tracked in the drop pool and their holder copy counts |
| `blood_buildmaster pool-remove SID` | Remove a finished build's files from the drop pool |
| `blood_buildmaster stats [HOURS]` | Print build counts, failures, and p50/p95 durations (default `24`, max `2160`) |
<!-- mdbooklet:avoid-break-end -->

### Standard Service Lifecycle Flags

Like every Hero one-binary Blood service, `blood_buildmaster` supports standard daemon controls:

```bash
blood_buildmaster --start          # Start under hero_proc (or screen if unavailable)
blood_buildmaster --stop           # Stop gracefully
blood_buildmaster --restart        # Restart the daemon
blood_buildmaster --status         # Exit 0 if running, 3 if stopped (--json supported)
blood_buildmaster --health         # Query live service health (--json supported)
blood_buildmaster --logs -n 200 -f # Tail service logs
blood_buildmaster --info --json    # Print service identity, version, and commit
blood_buildmaster --meta           # Print embedded schemas and happs manifest as JSON
blood_buildmaster --server         # Run daemon in the foreground
```

## Configuration Settings (`lab secrets`)

Blood Buildmaster reads its operational settings through `lab secrets get` at startup (and per push/schedule check). No secrets are stored in config files or passed on command lines.

<!-- mdbooklet:avoid-break-start -->
| Secret Key | Required | Purpose |
|---|---|---|
| `FORGE_TOKEN` | Yes | Read-only Forge token used by Git when cloning repositories for builds and dry runs |
| `BLOOD_BUILDMASTER_BUILD_IMAGE` | Required as `root` | Container image for local builds (for example `blood_build:0.0.28-ui1-rust1.99`); mandatory when running as `root` |
| `BLOOD_BUILDMASTER_TRIAL_HERO` | For `try` | Target Hero whose `hero_system_sal` runs trial containers (`local` or 64-hex router key) |
| `BLOOD_BUILDMASTER_PUSH_TOKEN` | For live moves | Forge token with push permissions for live promotions and lock updates |
| `BLOOD_BUILDMASTER_PUSH_NAME` | For live moves | Git committer name used on signed promotion and lock-update commits |
| `BLOOD_BUILDMASTER_PUSH_EMAIL` | For live moves | Git committer email used on signed promotion and lock-update commits |
| `BLOOD_BUILDMASTER_LOCKS_EVERY_MIN` | Optional | Interval in minutes for automatic lock updates on `locks`-tagged repositories (unset = disabled) |
| `BLOOD_BUILDMASTER_POOL_HERO` | Optional | 64-hex router key hosting the drop pool (default = local `hero_router`) |
| `BLOOD_BUILDMASTER_FAR_POOL` | Optional | Local router alias for the remote builders' drop pool (default `hero_builds`) |
<!-- mdbooklet:avoid-break-end -->

## Deploying on a Linux Host as `root`

In production, run `blood_buildmaster` with containerized local execution (`BLOOD_BUILDMASTER_BUILD_IMAGE`):

```bash
# 1. Build the release binary and the build container image (as a Docker-capable user)
make release image

# 2. Install binaries for root (hdocs is only needed if this host builds books)
sudo install -m 755 target/blood_buildmaster ~/hero/bin/hdocs /root/hero/bin/

# 3. Configure secrets and start the service in a root login shell (sudo su -)
printf %s blood_build:0.0.28-ui1-rust1.99 | lab secrets set BLOOD_BUILDMASTER_BUILD_IMAGE
printf %s local | lab secrets set BLOOD_BUILDMASTER_TRIAL_HERO
blood_buildmaster --start
blood_buildmaster builder-add ledger local
```

### Dual-Version Blood Build Images

During Blood compiler transitions, `make image` can bundle two Blood versions inside one container image so each repository automatically compiles with the version declared in its `workspace.blood`:

```bash
BLOOD_NEXT=0.0.28 \
BLOOD_NEXT_INSTALLER=<sha256-of-install.sh> \
make image
```

After rebuilding the image for a new Blood, Rust, or `blood_lib` UI release, update `BLOOD_BUILDMASTER_BUILD_IMAGE`, save the image (`docker save`) into the `hero_builds` drop pool, and point remote builders' `HERO_BUILDER_BLOOD_IMAGE` setting to `<image-name>@<drop-id>`.

### Enabling Live Promotions and Lock Pushes

```bash
printf %s <forge-push-token> | lab secrets set BLOOD_BUILDMASTER_PUSH_TOKEN
printf %s "Hero Buildmaster" | lab secrets set BLOOD_BUILDMASTER_PUSH_NAME
printf %s "buildmaster@ourworld.tf" | lab secrets set BLOOD_BUILDMASTER_PUSH_EMAIL

# Generate (on first run) and display the SSH commit-signing public key
blood_buildmaster push-setup
```

Register the printed `ssh-ed25519 ...` public key under **SSH / GPG Keys** on the Forge push account so signed promotion and lock commits show as verified.

<!-- mdbooklet:page-break -->

## Troubleshooting

<!-- mdbooklet:avoid-break-start -->
| Symptom | Cause | Resolution |
|---|---|---|
| Builder shows `No answer` or `did not answer in time` | Builder lacks `rpc_bin.sock`, is stopped, or its `hero_router` does not grant access | Update `hero_builder` (must have `rpc_bin.sock`), verify it is running, and grant your Buildmaster Hero access on the builder's `hero_router` |
| Promotion or lock update refuses live push | Push secrets missing or target branch rejects direct pushes | Run `blood_buildmaster push-setup`, set all three `BLOOD_BUILDMASTER_PUSH_*` secrets, register the SSH signing key, and verify branch push rules |
| Build fails immediately with `as root a build runs only in a container` | Running as `root` without `BLOOD_BUILDMASTER_BUILD_IMAGE` | Build the container image with `make image` and set `BLOOD_BUILDMASTER_BUILD_IMAGE` via `lab secrets set` |
| `try` fails with `nobody chose where trials run` | `BLOOD_BUILDMASTER_TRIAL_HERO` is unset and no `--hero` was provided | Set `BLOOD_BUILDMASTER_TRIAL_HERO` to `local` or a Hero's 64-hex router key |
| Build stays `Waiting` indefinitely | No enabled builder matches the requested platform/container requirement or all builders are busy/low on disk | Check `blood_buildmaster builders` (or the **Builders** tab) and inspect the `It waits` banner in the build detail view |
<!-- mdbooklet:avoid-break-end -->
