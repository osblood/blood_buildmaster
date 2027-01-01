# CLI and Service Operations

Every capability of Blood Buildmaster is accessible through the `hbuildmaster` command-line binary, which talks to the running daemon over `rpc_bin.sock` and never opens the SQLite database directly.

## Command-Line Reference

### Building and Inspecting Jobs

<!-- mdbooklet:avoid-break-start -->
| Command | Description |
|---|---|
| `hbuildmaster build REPO [REF] [flags]` | Start a build for `owner/name` on `REF` (default `development`). Flags: `--kind blood\|rust\|book`, `--path FOLDER`, `--platform NAME`, `--test`, `--force`, `--wait` |
| `hbuildmaster builds [REPO]` | List the newest builds, optionally filtered by repository |
| `hbuildmaster show SID` | Display one build's metadata and list its stored files with checksums |
| `hbuildmaster log SID` | Stream a build's log until completion (auto-reconnects across restarts) |
| `hbuildmaster cancel SID` | Cancel a queued or running build |
| `hbuildmaster remove SID` | Delete a finished build along with its log and stored files |
| `hbuildmaster fetch SID NAME TO` | Download one artifact from a finished build to local path `TO` |
| `hbuildmaster try SID SCRIPT [--image NAME]` | Run `SCRIPT` inside a disposable container (`ubuntu:24.04` default) with the build's files mounted at `/build` |
<!-- mdbooklet:avoid-break-end -->

### Builders, Tags, Promotions, Locks, Pool, and Stats

<!-- mdbooklet:avoid-break-start -->
| Command | Description |
|---|---|
| `hbuildmaster builders` | Probe all enabled builders and report live slots, RAM, disk, and version |
| `hbuildmaster builder-add NAME KEY [SERVICE]` | Register a builder (`KEY` = 64-hex router key or `local`; `SERVICE` = `blood_builder` or `hero_builder`) |
| `hbuildmaster builder-remove NAME` | Remove a builder from the scheduling list |
| `hbuildmaster builder-setup NAME` | What a builder in Blood has and lacks, and how its last install went |
| `hbuildmaster builder-install NAME` | Let it install what is missing |
| `hbuildmaster builder-blood NAME [VERSION [SHA256]]` | The versions of Blood there, or bring one. The builder keeps running |
| `hbuildmaster builder-blood-remove NAME VERSION` | Take a version of Blood away there |
| `hbuildmaster tags` | List all repository tags and their member repositories |
| `hbuildmaster tag REPO TAG,TAG` | Set comma-separated tags for `REPO` (use `-` to remove all tags) |
| `hbuildmaster tags-defaults` | Load the default Hero tag groups without removing custom tags |
| `hbuildmaster tag-build TAG [REF] [--test] [--force]` | Trigger builds for all repositories carrying `TAG` |
| `hbuildmaster promote FROM TO REPO.. [--tag TAG] [--dry-run]` | Promote repositories along `development` -> `integration` -> `main` |
| `hbuildmaster promotions` | List recent promotions |
| `hbuildmaster promotion SID` | Inspect one promotion and its per-repository steps (`promotion-log SID`, `promotion-cancel SID`) |
| `hbuildmaster push-setup` | Check Forge push readiness and print the Ed25519 commit-signing public key |
| `hbuildmaster locks REPO.. [--tag TAG] [--branch NAME] [--dry-run]` | Check or update `Cargo.lock` Hero dependencies |
| `hbuildmaster lock-runs` | List recent lock runs (`lock-run SID`, `lock-cancel SID`) |
| `hbuildmaster pool [NAME]` | Show drop pool replication settings and members (default `hero_builds`) |
| `hbuildmaster pool-member KEY ROLES LABEL` | Set member roles (`admin,writer,stores` or `none`) in the drop pool |
| `hbuildmaster pool-files [NAME]` | List build artifacts tracked in the drop pool and their holder copy counts |
| `hbuildmaster pool-remove SID` | Remove a finished build's files from the drop pool |
| `hbuildmaster stats [HOURS]` | Print build counts, failures, and p50/p95 durations (default `24`, max `2160`) |
<!-- mdbooklet:avoid-break-end -->

### Automatic Builds and Downloads

| Command | Description |
|---|---|
| `hbuildmaster watch [NAME] [--branch NAME] [--no-tests]` | Show what is built by itself; with `NAME` watch an account or `owner/name` too |
| `hbuildmaster unwatch NAME` | Stop watching |
| `hbuildmaster branches [REPO]` | The newest commit of each branch, and how its build and tests went |
| `hbuildmaster programs [BRANCH]` | The programs to download, and the command for it |

### Standard Service Lifecycle Flags

Like every Hero one-binary Blood service, `blood_buildmaster` supports standard daemon controls:

```bash
hbuildmaster --start          # Start under hero_proc (or screen if unavailable)
hbuildmaster --stop           # Stop gracefully
hbuildmaster --restart        # Restart the daemon
hbuildmaster --status         # Exit 0 if running, 3 if stopped (--json supported)
hbuildmaster --health         # Query live service health (--json supported)
hbuildmaster --logs -n 200 -f # Tail service logs
hbuildmaster --info --json    # Print service identity, version, and commit
hbuildmaster --meta           # Print embedded schemas and happs manifest as JSON
hbuildmaster --server         # Run daemon in the foreground
```

## Configuration Settings (`lab secrets`)

Blood Buildmaster reads its operational settings through `lab secrets get` at startup (and per push/schedule check). No secrets are stored in config files or passed on command lines.

<!-- mdbooklet:avoid-break-start -->
| Secret Key | Required | Purpose |
|---|---|---|
| `FORGE_TOKEN` | Yes | Read-only Forge token used by Git when cloning repositories for builds and dry runs |
| `BLOOD_BUILDMASTER_BUILD_IMAGE` | Required as `root` | Container image for local builds (for example `blood_build:0.0.28-0.0.29-ui3-rust1.99-ssl-pdf`); mandatory when running as `root` |
| `BLOOD_BUILDMASTER_TRIAL_HERO` | For `try` | Target Hero whose `hero_system_sal` runs trial containers (`local` or 64-hex router key) |
| `BLOOD_BUILDMASTER_PUSH_TOKEN` | For live moves | Forge token with push permissions for live promotions and lock updates |
| `BLOOD_BUILDMASTER_PUSH_NAME` | For live moves | Git committer name used on signed promotion and lock-update commits |
| `BLOOD_BUILDMASTER_PUSH_EMAIL` | For live moves | Git committer email used on signed promotion and lock-update commits |
| `BLOOD_BUILDMASTER_LOCKS_EVERY_MIN` | Optional | Interval in minutes for automatic lock updates on `locks`-tagged repositories (unset = disabled) |
| `BLOOD_BUILDMASTER_POOL_HERO` | Optional | 64-hex router key hosting the drop pool (default = local `hero_router`) |
| `BLOOD_BUILDMASTER_ADDRESS` | For downloads | The public address of the programs, such as `https://builds.twin.tf`. Without it there is no `install.sh` |
| `BLOOD_BUILDMASTER_FAR_POOL` | Optional | Local router alias for the remote builders' drop pool (default `hero_builds`) |
| `BLOOD_BUILDMASTER_POOL` | Optional | Our own pool, where the files of builders that stand alone go (default `blood_builds`) |
<!-- mdbooklet:avoid-break-end -->

## Deploying on a Linux Host as `root`

In production, run `blood_buildmaster` with containerized local execution (`BLOOD_BUILDMASTER_BUILD_IMAGE`):

```bash
# 1. Build the release binary and the build container image (as a Docker-capable user)
make release image

# 2. Install binaries for root (hdocs is only needed if this host builds books)
sudo install -m 755 target/hbuildmaster ~/hero/bin/hdocs /root/hero/bin/

# 3. Configure secrets and start the service in a root login shell (sudo su -)
printf %s blood_build:0.0.28-0.0.29-ui3-rust1.99-ssl-pdf | lab secrets set BLOOD_BUILDMASTER_BUILD_IMAGE
printf %s local | lab secrets set BLOOD_BUILDMASTER_TRIAL_HERO
hbuildmaster --start
hbuildmaster builder-add ledger local
```

### Dual-Version Blood Build Images

The image holds the Blood version that `blood_lib` names in `scripts/versions.sh`. While repositories move to a new version it also holds the one before, named there as `BLOOD_BEFORE`. Each repository compiles with the version in its own `workspace.blood`. `make image` needs no further settings; it prints the name of the image.

A version that is not in the image still builds: the build downloads it first. That takes longer, and fails when GitHub or the Ubuntu servers do not answer.

After rebuilding the image for a new Blood, Rust, or `blood_lib` UI release, update `BLOOD_BUILDMASTER_BUILD_IMAGE`, save the image (`docker save`) into the `hero_builds` drop pool, and point remote builders' `HERO_BUILDER_BLOOD_IMAGE` setting to `<image-name>@<drop-id>`.

### Enabling Live Promotions and Lock Pushes

```bash
printf %s <forge-push-token> | lab secrets set BLOOD_BUILDMASTER_PUSH_TOKEN
printf %s "Hero Buildmaster" | lab secrets set BLOOD_BUILDMASTER_PUSH_NAME
printf %s "buildmaster@ourworld.tf" | lab secrets set BLOOD_BUILDMASTER_PUSH_EMAIL

# Generate (on first run) and display the SSH commit-signing public key
hbuildmaster push-setup
```

Register the printed `ssh-ed25519 ...` public key under **SSH / GPG Keys** on the Forge push account so signed promotion and lock commits show as verified.

<!-- mdbooklet:page-break -->

## Troubleshooting

<!-- mdbooklet:avoid-break-start -->
| Symptom | Cause | Resolution |
|---|---|---|
| Builder shows `No answer` or `did not answer in time` | Builder lacks `rpc_bin.sock`, is stopped, or its `hero_router` does not grant access | Look whether it runs (`hbuilder --status`), and that the list names the right service, and grant your Buildmaster Hero access on the builder's `hero_router` |
| Promotion or lock update refuses live push | Push secrets missing or target branch rejects direct pushes | Run `hbuildmaster push-setup`, set all three `BLOOD_BUILDMASTER_PUSH_*` secrets, register the SSH signing key, and verify branch push rules |
| Build fails immediately with `as root a build runs only in a container` | Running as `root` without `BLOOD_BUILDMASTER_BUILD_IMAGE` | Build the container image with `make image` and set `BLOOD_BUILDMASTER_BUILD_IMAGE` via `lab secrets set` |
| `try` fails with `nobody chose where trials run` | `BLOOD_BUILDMASTER_TRIAL_HERO` is unset and no `--hero` was provided | Set `BLOOD_BUILDMASTER_TRIAL_HERO` to `local` or a Hero's 64-hex router key |
| A private repository fails with `could not read Username` | The builder has no token of the Forge | On the Hero of the builder: `lab secrets set FORGE_TOKEN_BUILD`, then `hbuilder --restart` |
| Build stays `Waiting` indefinitely | No enabled builder matches the requested platform/container requirement or all builders are busy/low on disk | Check `hbuildmaster builders` (or the **Builders** tab) and inspect the `It waits` banner in the build detail view |
<!-- mdbooklet:avoid-break-end -->
