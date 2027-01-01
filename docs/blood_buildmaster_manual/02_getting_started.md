# Getting Started

This five-minute walkthrough shows how to open the **Builds** app in Hero Navigator (`hnav`), start your first build, inspect live logs and downloadable files, and check the status of your builders, lock files, and release promotions.

## Prerequisites

Before following this walkthrough, confirm that:

1. `hero_router` is running on your workstation or target Hero.
2. `blood_buildmaster` is running on the local Hero (`hbuildmaster --status` exits with `0`) or on a peer Hero reachable through `hero_router`, or anywhere with [a network node of its own](03_feature_guides/08_its_own_node.md).
3. It has at least one builder: `hbuildmaster builders` shows one that is free. None yet? See [One Master and One Builder](./03_feature_guides/02_builder_fleet_and_pool.md#one-master-and-one-builder).
4. Your Hero identity has **admin** access on that `blood_buildmaster` if you plan to start builds, promotions, or lock updates (read-only browsing works for any authorized caller).

## Step 1: Open the Builds App in `hnav`

Blood Buildmaster ships its user interface (`Builds`) embedded inside the service binary and in `services/blood_buildmaster/happs/builds`. Launch it directly from the terminal:

```bash
# Open the Builds app for your local Hero
hnav --app blood_buildmaster/builds

# Open the Builds app on a remote Hero named "root"
hnav root:blood_buildmaster/builds

# Open directly from a local repository checkout (useful during development)
hnav --app /path/to/blood_buildmaster/services/blood_buildmaster/happs/builds
```

The window opens on the **Builds** tab, with seven tabs across the top: **Builds**, **Repositories** (each branch, its newest commit and how that went), **Downloads**, **Promotions**, **Lock files**, **Builders**, and **Numbers**. The list refreshes automatically every 5 seconds while you stay on the tab.

## Step 2: Trigger Your First Build

Click the red **+ New build** button in the top-right corner to open the build request dialog.

<!-- mdbooklet:image width="100%" align="center" caption="The New build modal lets you target one repository or a tagged group, pick a build kind (or auto-detect), specify a branch/tag/commit, and toggle test-only or forced rebuilds." -->
![New build modal in hnav](./img/02_new_build_modal.png)

Fill in the dialog:

1. **Build**: Choose **One repository** (or **A group** to build every repository carrying a tag such as `core` or `farm`).
2. **Repository**: Select a known repository from the dropdown or type any `owner/name` on your Forge. Only build repositories you trust.
3. **Kind**: Keep **Find out** to auto-detect Blood vs. Rust, or select **Book** and enter the book folder path (for example `docs/blood_doc_generator_manual`).
4. **Branch, tag or commit**: Defaults to `development`. You can pass any branch name, tag, or full 40-character commit hash.
5. **Options**: Check **Only run its tests, make no files** for a fast verification run, or **Build again, also when it is done already** to bypass deduplication.
6. Click **Build** (or **Build all** for a group).

Prefer the command line? The exact same build can be launched and streamed from your shell:

```bash
# Build a Blood repository and follow the log until completion
hbuildmaster build blood_code/blood_publisher --wait

# Build a documentation book into PDF and ebook
hbuildmaster build blood_code/blood_doc_generator \
  --path docs/blood_doc_generator_manual --wait
```

## Step 3: Follow the Log and Save Artifacts

As soon as you submit a single-repository build, the app navigates to the **Build** detail page. It polls the build status every 3 seconds and appends incoming log output every second.

<!-- mdbooklet:image width="100%" align="center" caption="Build detail screen for a completed documentation build, showing commit SHA, execution host, generated Files with Copy command buttons, and the complete build log." -->
![Build detail view with artifacts and log](./img/03_build_detail_log.png)

From this screen you can:

- **Watch live progress**: While the build is `Waiting` or `Running`, the **Log** card displays the trailing 30 lines (click **Whole log** to expand or **Copy** to copy the full text). Click **Stop** to cancel an active build.
- **Download output files**: Once the state pill turns **Done**, the **Files** card lists every artifact with its target platform and size. Click **Copy command** beside any file to copy its ready-to-run download command:

```bash
hbuildmaster fetch 0101 book.pdf ./book.pdf
```

- **Rebuild or clean up**: Use **Build again** to force a fresh build with the same settings, or **Remove** to delete a completed build along with its stored log and files.

## Step 4: Check Builders, Lock Files, and Promotions

Return to the main screen via **All builds** and explore the remaining tabs:

1. **Builders**: Confirm that your builders show **Answers** with free slots, memory, and disk space before launching large group builds.
2. **Lock files**: Click **Update lock files** and leave **Only look, change nothing** checked to audit whether any Rust repositories have outdated Hero dependencies—without pushing any commits.
3. **Promotions**: Click **New promotion** with **Only look, change nothing** enabled to verify that `development` merges cleanly into `integration` before running a live gated promotion.
4. **Numbers**: Switch between **A day**, **A week**, and **A month** to review total builds, failure counts, median run time, queue wait time, and per-repository build duration.
