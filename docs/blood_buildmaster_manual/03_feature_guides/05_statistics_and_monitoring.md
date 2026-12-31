# Build Statistics

Blood Buildmaster records a lightweight `BuildStat` entry for every finished build (`done`, `failed`, or `cancelled`) inside the same SQLite transaction that marks the build complete. Statistics are retained for **90 days** and survive even after individual build records, logs, and artifact directories are pruned or deleted.

<!-- mdbooklet:image width="100%" align="center" caption="The Numbers tab summarizes build volume, failures, median build duration, median queue wait, active jobs, and per-repository performance over a day, week, or month." -->
![Build statistics view in hnav](../img/07_stats_numbers.png)

## Reading the Numbers View

Open the **Numbers** tab in **Builds** and switch the time window between **A day** (24 hours), **A week** (168 hours), and **A month** (720 hours). The CLI supports any window from `1` to `2160` hours (90 days).

### Top-Level KPI Cards

<!-- mdbooklet:avoid-break-start -->
| Metric | Meaning |
|---|---|
| **Builds** | Total completed builds (`done` + `failed` + `cancelled`) in the selected window |
| **Failed** | Count of builds that ended in `failed` (highlighted in red when non-zero) |
| **Usual time** | Median (`p50`) run duration of successful (`done`) builds |
| **Usual wait** | Median (`p50`) time builds spent waiting in `queued` before a builder started them |
| **Now running** | Number of builds actively executing across local and remote builders right now |
<!-- mdbooklet:avoid-break-end -->

Below the KPI cards, the **Repository** table ranks repositories from most-built to least-built, showing total builds, failed builds, and median (`p50`) duration per repository.

## Querying Extended Percentiles via CLI

The CLI `stats` command reports both median (`p50`) and tail (`p95`) timings overall, per builder, and per repository, along with current queue depth:

```bash
# Last 24 hours (default)
blood_buildmaster stats

# Last 7 days (168 hours)
blood_buildmaster stats 168

# Last 30 days (720 hours)
blood_buildmaster stats 720
```

A rising **Usual wait** (`queued_p50_s` / `queued_p95_s`) while **Now running** stays near your fleet's slot capacity is the clearest signal to add another `hero_builder` node via `builder-add`.

<!-- mdbooklet:page-break -->
