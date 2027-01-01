# Builds, Groups, and Artifacts

Blood Buildmaster handles single-repository builds, tag-based group builds, test-only verification runs, local artifact downloads, and isolated container trials through one unified queue.

## Single-Repository Builds and Auto-Detection

When you request a build with `--kind auto` (the default, labeled **Find out** in `hnav`), the service inspects the repository root at the requested ref:

1. If `--path` is provided, the build is treated as a **book** (`hdocs`).
2. Otherwise, if `workspace.blood` or `package.blood` exists at the repository root, the build is classified as **Blood** and queued for a Linux x86\_64 container-capable builder.
3. Otherwise, if `Cargo.toml` exists at the repository root, the build is classified as **Rust** and queued for any builder supporting the requested platforms.

If none of those markers are present, the build fails immediately with an explanatory error in its detail view and log.

### Deduplication and `--force`

Unless you pass `--force` (or check **Build again, also when it is done already**), `build_start` avoids redundant work:

- If an identical build (`repo`, `git_ref`, `kind`, `level`, `path`, `platforms`) is already **queued** or **running**, Buildmaster returns that existing build SID instead of creating a duplicate.
- If `git_ref` is a full 40-character commit SHA and a **done** Rust or book build already exists for that commit, Buildmaster returns the completed build.
- **Blood builds never reuse a completed build**, even for an exact commit SHA, because Blood repositories always compile against the latest `blood_lib` on their branch.

## Tagged Repository Groups

Repositories can be organized into named groups called **tags** (lowercase letters, digits, `_`, and `-`, up to 32 characters each). Tags let you trigger fleet-wide builds, promotions, or lock updates with a single command or dropdown selection.

Load the standard Hero tag catalog with:

```bash
hbuildmaster tags-defaults
```

<!-- mdbooklet:avoid-break-start -->
| Default Tag | Scope |
|---|---|
| `core` | Bootstrap Hero runtime services (`hero_router`, `hero_proc`, `hero_db`, `hero_navigator`, `hero_reflex`, `hero_code`, `hero_lab`) |
| `platform` | Shared platform services (search, proxy, memory, foundry, CLI) |
| `lib` | Shared libraries (`hero_lib`, `hero_lib_osis`, `hero_system_sal`, `hero_ui_components`) |
| `farm` | Build farm components (`hero_build_master`, `hero_rust_builder`, `hero_base_builder`, `hero_lab`) |
| `office` | Document, spreadsheet, presentation, slide, and whiteboard applications |
| `ai` | Agents, AI brokers, embedders, voice, translation, and video providers |
| `person` | Personal Hero applications (communicator, planner, ledger, mail, meetings) |
| `provider` | Capacity brokers and provider services |
| `geomind` | All `geomind_code/*` fleet repositories |
<!-- mdbooklet:avoid-break-end -->

You can also create custom tags, update repository memberships, or trigger a group build from the CLI:

```bash
# Assign custom tags (replaces existing tags on that repository)
hbuildmaster tag blood_code/blood_office apps,locks

# Remove all tags from a repository
hbuildmaster tag blood_code/blood_office -

# Build every repository carrying the "core" tag on development
hbuildmaster tag-build core development

# Run test-only verification across a tag group
hbuildmaster tag-build farm --test --force
```

## Artifact Storage, Downloads, and Retention

Every completed build stores its output files under `$PATH_VAR/blood_buildmaster/builds/<sid>/files` alongside its build `log`. For apps built on remote `hero_builder` nodes, artifacts are fetched from the builder's drop pool before the build transitions to `done`, and each `BuiltFile` records its filename, target platform, byte size, SHA-256 checksum, and drop-pool hash.

### Downloading Artifacts

In `hnav`, open any completed build and click **Copy command** beside the desired file in the **Files** card, or run `fetch` directly:

```bash
# List the files left by a build
hbuildmaster show 0101

# Download one artifact to the current directory
hbuildmaster fetch 0101 book.pdf ./book.pdf
```

### Automatic Retention Policy

To keep disk usage bounded while preserving recent history for debugging, Blood Buildmaster keeps every build for **7 days**. Older ones stay when they are:

- one of the **2 newest good builds**, or of the **2 newest others**, of the same repository, branch, kind and level,
- of the newest commit of a watched branch, offered for download, or kept by name (`hbuildmaster keep`).

Older build folders and their artifacts are pruned automatically, while their summary metrics remain in 90-day statistics (`stats`). You can also remove any finished build manually with `hbuildmaster remove <sid>` or the **Remove** button in `hnav`.

## Testing Finished Binaries in Fresh Containers (`try`)

After an app build completes, you can smoke-test its output files inside an isolated, disposable container managed by `hero_system_sal`:

```bash
hbuildmaster try 0101 '/build/hpub --info'
hbuildmaster try 0101 '/build/my_bin --version' --image ubuntu:24.04
```

Buildmaster copies the build's files into `/build` inside a brand-new container, runs your shell script, captures up to 64 KiB of combined output and the exit code, and destroys the container immediately afterward. The container cannot see any host directories. Set `BLOOD_BUILDMASTER_TRIAL_HERO` to `local` or a 64-hex router key to choose which Hero's `hero_system_sal` executes trials.

<!-- mdbooklet:page-break -->
