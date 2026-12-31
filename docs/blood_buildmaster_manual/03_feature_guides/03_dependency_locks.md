# Dependency Lock Updates

Keeping `Cargo.lock` synchronized across dozens of interdependent Hero Rust repositories is repetitive and error-prone by hand. Blood Buildmaster automates lock-file updates in dependency order, verifies each updated repository with a full build and test run, and pushes signed commits only when verification passes.

<!-- mdbooklet:image width="100%" align="center" caption="A completed dry-run lock check on the development branch showing each inspected repository and its status (Up to date, Behind, Updated, Failed, or Passed over)." -->
![Dependency lock-run detail view in hnav](../img/05_locks_detail.png)

## How a Lock Run Works

Lock runs operate sequentially—one at a time, sharing the service's clean repository copies—so updates never collide with active promotions:

1. **Dependency ordering**: Repositories are sorted so upstream libraries (such as `hero_lib` and `hero_lib_osis`) are updated before downstream services that depend on them.
2. **Hero-only scope**: Only Hero Git dependencies referenced in `Cargo.lock` are advanced to the newest commit of their tracked branch. Third-party crate versions stay untouched, and an upstream commit that only changed another `Cargo.lock` does not trigger cascading churn.
3. **Blood repositories**: Blood repositories do not carry lock files to advance—builders always compile Blood programs against the latest `blood_lib` of their branch—so they are immediately marked **Up to date**.
4. **Dry-run vs. live push**:
   - With **Only look, change nothing** (`--dry-run`), Buildmaster reports which repositories are `Up to date` and which are `Behind`, listing every dependency movement as `<owner/name> <old7> -> <new7>`. Nothing is built or pushed.
   - Without `--dry-run`, each behind repository receives a signed commit updating its `Cargo.lock`, is built and tested on a temporary gate branch, and is pushed non-destructively (never force-pushed) to the target branch.
5. **Failure isolation**: If one repository fails to build or test during a lock run, Buildmaster marks that row **Failed** and continues processing the remaining repositories in the run.

## Running Lock Checks in `hnav` or the CLI

In **Builds**, open the **Lock files** tab and click **Update lock files**:

1. Choose **One repository** or **A group** (for example the `locks` or `core` tag).
2. Pick the target branch: `development`, `integration`, or `main`.
3. Keep **Only look, change nothing** checked for a safe audit, or uncheck it to build, test, and push updates (requires push credentials—see [CLI and Service Operations](../05_cli_and_operations.md)).

From the command line:

```bash
# Dry-run check across all repositories tagged "locks" on development
blood_buildmaster locks --tag locks --dry-run

# Dry-run check on specific repositories on integration
blood_buildmaster locks lhumina_code/hero_proxy lhumina_code/hero_lab \
  --branch integration --dry-run

# Live update: build, test, and push updated Cargo.lock files
blood_buildmaster locks --tag locks --branch development

# List recent lock runs, inspect one, or cancel a running update
blood_buildmaster lock-runs
blood_buildmaster lock-run 0101
blood_buildmaster lock-cancel 0101
```

## Scheduling Periodic Lock Runs

By default, nothing runs automatically. To enable unattended periodic lock updates for every repository carrying the `locks` tag on `development`, set `BLOOD_BUILDMASTER_LOCKS_EVERY_MIN` (in minutes) via `lab secrets set`:

```bash
printf %s 120 | lab secrets set BLOOD_BUILDMASTER_LOCKS_EVERY_MIN
```

Leave this setting unset (or omit the `locks` tag on those repositories) if another build farm already updates their lock files, to avoid competing pushes.
