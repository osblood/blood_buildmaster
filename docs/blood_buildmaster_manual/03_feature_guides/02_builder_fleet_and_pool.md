# Builder Fleet and Drop Pool

Blood Buildmaster delegates all Blood and Rust program compilation to one or more `hero_builder` services reachable over `hero_router`, and transfers finished binaries through the router's **drop pool**.

<!-- mdbooklet:image width="100%" align="center" caption="The Builders tab queries every enabled builder in real time, displaying reachability, active and queued jobs, free build slots, free RAM, free disk space, and running builder commit." -->
![Builders fleet status view in hnav](../img/06_builders.png)

## Managing Builders

Every builder is registered by a short lowercase name (letters, digits, and `_`) and either `local` (the `hero_builder` running on the same Hero) or the 64-hex `hero_router` key of a remote builder machine.

<!-- mdbooklet:avoid-break-start -->
```bash
# Register a remote builder by its 64-hex hero_router key
blood_buildmaster builder-add eu_builder_1 <64-hex-router-key>

# Register the builder running on this same Hero
blood_buildmaster builder-add here local

# Query every enabled builder right now
blood_buildmaster builders

# Remove a builder from the scheduling list
blood_buildmaster builder-remove eu_builder_1
```
<!-- mdbooklet:avoid-break-end -->

When you add or check a builder, Blood Buildmaster probes `hero_builder` (and falls back automatically to the legacy service name `hero_rust_builder` if needed) over `rpc_bin.sock`. Ensure the remote builder's `hero_router` allows your Buildmaster Hero to call its builder service; otherwise checks report `no answer` or timeout after 20 seconds.

## How Placement Scheduling Works

When a Blood or Rust build is queued, the remote scheduler polls enabled builders and filters out any node that:

- Does not respond or returns an error.
- Does not support one of the requested Rust target platforms (`linux-musl-x86_64`, `linux-musl-arm64`, `linux-x86_64`, `linux-arm64`, `macos-arm64`, `macos-x86_64`, `windows-x86_64`).
- Cannot run Linux x86\_64 containers (required for Blood builds).
- Has a self-update pending (`update_pending`) or is above its high disk-space watermark (`above_high_watermark`).
- Has zero free build slots (`free_slots == 0`).

Among the eligible builders, Blood Buildmaster hands the job to the builder with the **most free slots**. If no builder can currently take the job, the build stays `queued` and its `waits_for` message explains why (visible in the Build detail screen and `blood_buildmaster builds`).

## Managing the Drop Pool (`hero_builds`)

Remote builders publish compiled binaries into a shared `hero_router` drop pool (default name: `hero_builds`). Before marking a build `done`, Blood Buildmaster downloads the artifacts from the drop pool to its local build directory and stores each file's 48-hex drop hash.

If your Buildmaster Hero operates a different local pool with the same name as a remote builder's pool, introduce the remote pool under an alias (`pool_introduce` with `local_name`) and set `BLOOD_BUILDMASTER_FAR_POOL` to that alias. To inspect or manage a pool hosted on another Hero's router, set `BLOOD_BUILDMASTER_POOL_HERO` to that router's 64-hex key.

### Drop Pool Commands

All pool operations require admin access and are authorized by the target `hero_router`:

<!-- mdbooklet:avoid-break-start -->
```bash
# Show pool configuration, replication copies, max file size, and members
blood_buildmaster pool
blood_buildmaster pool hero_builds

# Grant or update a Hero's roles in the pool (comma-separated: admin, writer, stores, or none)
blood_buildmaster pool-member <64-hex-router-key> writer,stores eu_builder_1

# Revoke a Hero's access by setting roles to none
blood_buildmaster pool-member <64-hex-router-key> none eu_builder_1

# List all artifacts from completed builds currently tracked in the pool and their copy counts
blood_buildmaster pool-files hero_builds

# Delete a completed build's artifacts from the drop pool
blood_buildmaster pool-remove 0101
```
<!-- mdbooklet:avoid-break-end -->

<!-- mdbooklet:page-break -->
