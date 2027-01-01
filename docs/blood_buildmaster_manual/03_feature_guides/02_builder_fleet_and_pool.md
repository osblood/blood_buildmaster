# Builder Fleet and Drop Pool

Blood Buildmaster delegates all Blood and Rust app compilation to one or more builders that it reaches over `hero_router`, and transfers finished binaries through the router's **drop pool**.

<!-- mdbooklet:image width="100%" align="center" caption="The Builders tab queries every enabled builder in real time, displaying reachability, active and queued jobs, free build slots, free RAM, free disk space, and running builder commit." -->
![Builders fleet status view in hnav](../img/06_builders.png)

## Two Builders to Choose From

| Service | Written in | Builds | Use it |
|---|---|---|---|
| `blood_builder` (app `hbuilder`) | Blood | Blood and Rust | for a new set-up |
| `hero_builder` | Rust | Blood and Rust | on the machines of the big farm |

Both answer the same calls, so one master can use both kinds at the same time. A Hero is on the list once: with one builder, not with both.

## One Master and One Builder

Both run under the same user of one Hero:

```bash
hbuildmaster --start
hbuilder --start
printf %s my_builder  | lab secrets set HERO_BUILDER_NODE_NAME
printf %s my_pool     | lab secrets set HERO_BUILDER_POOL     # a drop pool that this Hero may write in
lab secrets set FORGE_TOKEN_BUILD                             # the token on standard input; for private repositories
hbuilder --restart
hbuildmaster builder-add my_builder local blood_builder
```

Then see it work: `hbuildmaster builders` shows one line, and each of these ends with `done`:

```bash
hbuildmaster build blood_code/blood_oschema --wait            # Blood
hbuildmaster build lhumina_research/hero_telephone --wait     # Rust
```

## Managing Builders

Every builder is registered by a short lowercase name (letters, digits, and `_`) and either `local` (the builder on the same Hero) or the 64-hex `hero_router` key of a remote builder machine.

<!-- mdbooklet:avoid-break-start -->
```bash
# Register a remote builder by its 64-hex hero_router key
hbuildmaster builder-add eu_builder_1 <64-hex-router-key>

# Register the builder running on this same Hero
hbuildmaster builder-add here local

# Say which service it is, when both kinds run there
hbuildmaster builder-add here local blood_builder

# Query every enabled builder right now
hbuildmaster builders

# Remove a builder from the scheduling list
hbuildmaster builder-remove eu_builder_1
```
<!-- mdbooklet:avoid-break-end -->

**The same in the app:** on the tab **Builders**, press **Add a builder**. With the button at the end of a row you send a builder no builds for a while, or take it off the list.

![Add a builder in the app](../img/08_add_builder.png)

When you name no service, the master tries `hero_builder`, then `blood_builder`, then the old name `hero_rust_builder`, and uses the first that answers. **When both kinds run on that Hero, name the one you mean.** Ensure the remote builder's `hero_router` allows your Buildmaster Hero to call its builder service; otherwise checks report `no answer` or timeout after 20 seconds.

## How Placement Scheduling Works

When a Blood or Rust build is queued, the remote scheduler polls enabled builders and filters out any node that:

- Does not respond or returns an error.
- Does not support one of the requested Rust target platforms (`linux-musl-x86_64`, `linux-musl-arm64`, `linux-x86_64`, `linux-arm64`, `macos-arm64`, `macos-x86_64`, `windows-x86_64`).
- Cannot run Linux x86\_64 containers (required for Blood builds).
- Has a self-update pending (`update_pending`) or is above its high disk-space watermark (`above_high_watermark`).
- Has zero free build slots (`free_slots == 0`).

Among the eligible builders, Blood Buildmaster hands the job to the builder with the **most free slots**. If no builder can currently take the job, the build stays `queued` and its `waits_for` message explains why (visible in the Build detail screen and `hbuildmaster builds`).

## Managing the Drop Pool (`hero_builds`)

Builders publish compiled binaries into a `hero_router` drop pool. A builder on this Hero says itself which one it uses (`HERO_BUILDER_POOL`), and needs no setting here. Builders on other Heroes share one (default name: `hero_builds`). Before marking a build `done`, Blood Buildmaster downloads the artifacts from the drop pool to its local build directory and stores each file's 48-hex drop hash.

If your Buildmaster Hero operates a different local pool with the same name as a remote builder's pool, introduce the remote pool under an alias (`pool_introduce` with `local_name`) and set `BLOOD_BUILDMASTER_FAR_POOL` to that alias. To inspect or manage a pool hosted on another Hero's router, set `BLOOD_BUILDMASTER_POOL_HERO` to that router's 64-hex key.

### Drop Pool Commands

All pool operations require admin access and are authorized by the target `hero_router`:

<!-- mdbooklet:avoid-break-start -->
```bash
# Show pool configuration, replication copies, max file size, and members
hbuildmaster pool
hbuildmaster pool hero_builds

# Grant or update a Hero's roles in the pool (comma-separated: admin, writer, stores, or none)
hbuildmaster pool-member <64-hex-router-key> writer,stores eu_builder_1

# Revoke a Hero's access by setting roles to none
hbuildmaster pool-member <64-hex-router-key> none eu_builder_1

# List all artifacts from completed builds currently tracked in the pool and their copy counts
hbuildmaster pool-files hero_builds

# Delete a completed build's artifacts from the drop pool
hbuildmaster pool-remove 0101
```
<!-- mdbooklet:avoid-break-end -->

<!-- mdbooklet:page-break -->

## A builder that is one program

A `blood_builder` can [stand alone](https://forge.ourworld.tf/blood_code/blood_builder/src/branch/development/docs/blood_builder_manual/13_stands_alone.md): without `hero_router`, `hero_proc` and drop pool on its machine. Use the key that `hbuilder alone` shows, and give that key a name on your router (`remote_router_set`):

```bash
hbuildmaster builder-add my_mac <64-hex key of the builder> blood_builder
hbuildmaster builder-setup my_mac          # what is missing there
hbuildmaster builder-install my_mac        # install it
hbuildmaster builder-blood my_mac 0.0.29   # bring a version of Blood
```

The master fetches the files of a build from that builder itself, checks them, and puts them in its own pool (`BLOOD_BUILDMASTER_FAR_POOL`), so there are copies on other machines as before.
