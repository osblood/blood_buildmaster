# Release Promotion

Release promotion moves one or more repositories up the three Hero release channels—`development` -> `integration` -> `main`—with automated merge checks, dependency branch rewriting, build-and-test gating, and SSH-signed commits.

<!-- mdbooklet:image width="100%" align="center" caption="A completed dry-run promotion from development to integration showing each repository's resolved commit, Can be moved status, and full git verification log." -->
![Release promotion dry-run detail view in hnav](../img/04_promotion_detail.png)

## Channel Progression Rules

Promotions always move strictly upward:

- `development` -> `integration` (1 hop)
- `integration` -> `main` (1 hop)
- `development` -> `main` (2 hops: all selected repositories are promoted from `development` to `integration` first, and only after that succeeds are they promoted from `integration` to `main`)

## Safety Guarantees

Every live promotion follows a strict four-phase pipeline designed to prevent broken or half-merged releases:

1. **All-or-nothing preflight check**: Buildmaster fetches every selected repository into its isolated working copy and tests the merge locally. A target branch that is not there yet is made at the end. If **any** repository has a merge conflict, or not even the source branch, the entire promotion stops immediately and **nothing is moved**.
2. **Dependency-ordered rewriting and signing**: Repositories are processed upstream-first. For each repository, Buildmaster merges the source branch, rewrites Hero dependencies in `Cargo.toml` to point at the target channel, updates `Cargo.lock` to match, and creates an SSH-signed commit.
3. **Temporary gate branch (`promotion_<sid>_gate_<target>`)**: Before touching the target branch, Buildmaster pushes the signed commit to a temporary branch named `promotion_<sid>_gate_<target>`, triggers both a **release build** and a **test run** of that exact commit, waits up to 6 hours for both to pass, and deletes the temporary branch afterward.
4. **Fail-fast, non-forced push**: Only after both gate builds succeed does Buildmaster push the commit to the target branch—never with `--force`. If a repository fails its gate build or the target branch moved concurrently on the Forge, the promotion stops immediately; repositories already promoted earlier in the run remain moved, and remaining repositories are marked **Passed over** (`skipped`).

## Blood Repositories

A Blood repository is built with the newest `blood_lib`, and where it needs them `blood_oschema`, `poraui` and `blood_mycelium`, **of the same branch**. So:

- On the gate branch, a builder takes those of the **target** branch. One that has no such branch yet is taken from `development`, and the log says so.
- In a promotion of several repositories, the libraries go first. One that lacks the target branch **goes along by itself**, and the log says so: that makes its branch. A library that has the branch moves only when you name it.

## Running a Promotion

Always start with a dry run (**Only look, change nothing** / `--dry-run`) to confirm clean merges before pushing.

In **Builds**, open the **Promotions** tab and click **New promotion**:

1. Choose **One repository** or **A group** (tag).
2. Select the **From** channel (`development` or `integration`) and **To** channel (`integration` or `main`).
3. Leave **Only look, change nothing** checked and click **Look** to inspect the dry-run plan.
4. Once every step shows **Can be moved** (or **Was there already**), run a new promotion with **Only look, change nothing** unchecked to execute the gated push.

From the command line:

```bash
# Dry-run promotion of a tagged group from development to integration
hbuildmaster promote development integration --tag core --dry-run

# Live gated promotion of two repositories
hbuildmaster promote development integration \
  blood_code/blood_buildmaster blood_code/blood_publisher

# Inspect recent promotions, details, live logs, or cancel an active run
hbuildmaster promotions
hbuildmaster promotion 0201
hbuildmaster promotion-log 0201
hbuildmaster promotion-cancel 0201
```

## Push Readiness Prerequisites

Live promotions (and live lock updates) require three secrets on the Buildmaster Hero—`BLOOD_BUILDMASTER_PUSH_TOKEN`, `BLOOD_BUILDMASTER_PUSH_NAME`, and `BLOOD_BUILDMASTER_PUSH_EMAIL`—plus registering Buildmaster's Ed25519 commit-signing public key on that Forge account. Run `hbuildmaster push-setup` at any time to verify readiness and display the public key. Note that promotions push directly rather than opening pull requests, so target branches must allow direct pushes from the configured push account.
