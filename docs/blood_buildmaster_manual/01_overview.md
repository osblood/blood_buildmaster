# Overview and Capabilities

**The build master has every change of our code built and tested on other machines, and puts what is good on the web for everybody.** The program is called `hbuildmaster`. It does not build apps itself: it takes the requests, gives them to builders, and keeps the results.

> **Part of Hero OS.** [Hero OS](https://bloodos.twin.tf/hero-os/) is all our apps together: one place to work for people and agents, on a machine that is yours. `hbuildmaster` is one of them. All that you install from our website comes from ours, [builds.twin.tf](https://builds.twin.tf/latest/development/).

## Why we made it

You change one line in an app. Does it still build? Do its tests pass? Does it also run on a machine that is not yours? You can find out by hand, for one app. With dozens of repositories that build on each other, somebody forgets one, and the next person who installs it finds the fault.

"It works on my machine" is not enough for us. So each change is built somewhere else, in a clean place, and tested there. Only what went well is offered to others.

## What it does

| You can | With |
|---|---|
| have each new commit built and tested, without asking | [automatic builds](03_feature_guides/06_automatic_builds_and_downloads.md) |
| download the newest good apps with `curl`, with their checksums | the same page |
| ask for one build, or for a whole group, and follow the log | [builds and groups](03_feature_guides/01_builds_and_groups.md) |
| try a finished app in a container that nobody used before | `hbuildmaster try` |
| move repositories from `development` to `integration` and `main` | [release promotion](03_feature_guides/04_release_promotion.md) |
| bring the lock files of Rust repositories up to date | [dependency locks](03_feature_guides/03_dependency_locks.md) |
| see how long builds take and how often they fail | [statistics](03_feature_guides/05_statistics_and_monitoring.md) |

It builds three kinds of things, and sees by itself which one a repository is:

<!-- mdbooklet:avoid-break-start -->
| What | It is this when | Where it is built | What comes out |
|---|---|---|---|
| **An app in Blood** | `workspace.blood` or `package.blood` is in the root | on a builder: in a container on Linux | the apps |
| **An app in Rust** | `Cargo.toml` is in the root | on a builder | the apps |
| **A book** | you give its folder with `--path` | here, with `hdocs` | `book.pdf` and `book.html` |
<!-- mdbooklet:avoid-break-end -->

With `--test` it only runs the tests, and keeps no files.

<!-- mdbooklet:image width="100%" align="center" caption="The app Builds in the Navigator: the last builds, with branch, commit, builder and time. Some failed: that is what it is for." -->
![Builds overview in hnav](./img/01_builds_list.png)

## How it fits together

<!-- mdbooklet:image width="100%" align="center" caption="From a new commit to an app that everybody can download" -->
![Who asks, hbuildmaster, the builders, and where the result is kept](svg/parts.svg)

1. Each minute it asks the Forge, our server for Git, which repositories have a new commit. You can also ask for a build, in the app **Builds** or with the command.
2. It gives each build to the **builder** with the most room. A builder is a machine that runs `hbuilder`, or `hero_builder`, the one in Rust. Calls to other machines go through the router, `hrouter`.
3. The builder puts finished apps in the **drop pool**: a store of files that can keep copies on more machines. The build master takes them from there to its own disk.
4. Builds, logs and files are in one folder, `~/hero/var/blood_buildmaster`. The lists are in SQLite.
5. The newest good apps of each branch are on the web, through our proxy.

More in [Architecture](04_architecture.md).

## What makes it different

- **A bad build changes nothing for others.** The good one before it stays on the web until a newer one is good.
- **A stop in the middle loses nothing.** Builders go on while the build master is away, and it follows them again when it is back. A book that it was making begins again.
- **A release moves only after a test.** The exact commit is built and tested on a branch of its own first. No push is ever forced.
- **You can give the app and keep the code.** One repository at a time can have its apps open to everybody while it is private.
- **It needs no webhook.** It asks the Forge itself, so it also works on a machine that the Forge cannot reach.

It is made for our repositories. A general build server runs any steps that you write down, for any language. This one knows Blood, Rust and our books, and nothing else.

## How far it is

- **It works:** it builds all of `blood_code`, our repositories in Blood, for Linux on Intel and AMD and for the Mac with Apple silicon. The result is on `builds.twin.tf`.
- **Most machines on the list still run the builder in Rust.** Both kinds work with it at the same time.
- **Our Rust repositories** are still built by the build master in Rust.
- **Not made yet:** static analysis, a text that asks an AI to repair a failed build, and older fixes brought to `main` alone. See [Compared with hero_build_master](03_feature_guides/07_compared_with_hero_build_master.md).
- **A build runs the code of others.** So only an admin may start one. Whoever the router lets in may look.

## Where to go

| You want to | Read |
|---|---|
| download an app, or reach a build master on another machine | [Connect to the build master](03_feature_guides/08_connect.md) |
| make your first build | [Getting started](02_getting_started.md) |
| set one up. One build master and one builder on the same Hero are enough | [One master and one builder](03_feature_guides/02_builder_fleet_and_pool.md#one-master-and-one-builder) |
| look up a command or a setting | [CLI and operations](05_cli_and_operations.md) |
| know how it is made, and what keeps the code of others apart | [Architecture](04_architecture.md) |
| call it from your own program | the last chapter, with all schemas |
