# Compared with hero_build_master

**What the farm is for, this service does too. What it does not do is mostly the work of another Blood service, or of the builders.** State of 1 January 2027.

## In both

| What | Here |
|---|---|
| Build Blood and Rust on many machines, with queue, log and cancel | **Builds** |
| A new commit on a release branch is built and tested | **Repositories**; it asks the Forge, and needs no webhook |
| The state of each repository and branch | **Repositories** |
| Download the newest programs over HTTP | **Downloads**; `hero_build_master` has `/packed/...`, here the addresses are `latest/...` |
| The same files as a file system (`vfs`), for the proxy and WebDAV | the domain `vfs` |
| Several copies of each file, in a drop pool | the domain `pool` |
| Old builds go after a week | by itself |
| Move repositories from `development` to `integration` and `main`, in order | **Promotions** |
| Bring `Cargo.lock` up to date | **Lock files** |
| Groups of repositories, numbers, the list of builders | tags, **Numbers**, **Builders** |

## Only here

Books (`--kind book`), and trying a program in a container of its own (`hbuildmaster try`).

## Only there

| What | Why not here |
|---|---|
| Static analysis, and a text that asks an AI to repair a failed build | not made yet |
| Keep one build for ever (pin) | not made yet: put a build on a branch of its own |
| Older fixes brought to `main` alone (backports) | not made yet |
| Taking on a builder with one token, and its network test | `builder-add` with the key of its router; its router must let ours in |
| The Forge over JSON-RPC, documents and metadata of repositories, files that people upload | other services do that |
| Updating the builders | they update themselves |
| Programs for macOS in Blood | no builder in Blood runs on a Mac yet |
