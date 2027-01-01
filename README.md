# blood_buildmaster

The build master in Blood: it takes a request for a build, keeps its log and its files, and can try the result in a fresh container.

| What | Where it is built |
|---|---|
| a Blood repository | on a builder (`hero_builder`), in a container, with its own Makefile |
| a book | here, with `hdocs` |
| a Rust repository | on a builder (`hero_builder`), chosen by the room it has |

All calls go over `rpc_bin.sock`, also those to another Hero: hero_router carries them there. There is no HTTP and no JSON in this service, and no network node of its own. **How to connect, from here or from another Hero: [Connect to the Build Master](docs/blood_buildmaster_manual/03_feature_guides/08_connect.md).**

## Use

```bash
make run                                                  # build, install, start under hero_proc
hbuildmaster build blood_code/blood_publisher --wait
hbuildmaster build lhumina_code/hero_system_sal --path docs/hero_system_sal_manual --wait
hbuildmaster builder-add root <router key>           # a machine that builds
hbuildmaster builder-add here local                  # the builder of this same Hero
hbuildmaster build lhumina_code/hero_proxy --kind rust --wait
hbuildmaster show <sid>                              # the files it left
hbuildmaster try <sid> '/build/hpub --info'
```

`hbuildmaster --help` has all of it. Without `--kind` it looks at the repository: `workspace.blood` is Blood, `Cargo.toml` is Rust, and `--path` makes it a book.

## The app Builds

In the Navigator, out of this program: ask for a build of one repository or of a group, follow its log, stop it, build again, move repositories to the next branch, update lock files, and see the builders and how the builds of a week went. It is in `services/blood_buildmaster/happs2/builds` (Hero Navigator) and, the same, in `happs2/builds` (`hnav`).

```bash
hnav --app blood_buildmaster/builds      # that of this Hero
hnav root:blood_buildmaster/builds       # that of the Hero that you call root
```

Asking for something needs an admin there. A promotion and a lock update begin as "only look, change nothing"; without that they push to the Forge, which needs the push token on that Hero. Files are saved with the command that the app copies.

## How it works

- **Programs are made by the builders, in Blood and in Rust alike.** The master asks the builder with the most room with the same call; the builder looks at the repository and knows what it is. It builds Blood in a new container, from an image with Blood, a C compiler and the libraries for windows: a user without rights, 8 cores, 12 GB, no token, and of that machine only the checkouts and the log. Beside the repository lie `blood_lib`, `blood_oschema` and, for a window, `poraui`, and it builds with the libraries named in `lib.rev`. A builder can do this since `hero_builder` of 2026-12-30; the account `hero.builder` reads the repositories.
- **Here are made** books, one at a time, and the moves of lock files; and of a build without `--kind` the repository is looked at here first. The setting `BLOOD_BUILDMASTER_BUILD_IMAGE` names the image for these: each step gets a new container from `hero_system_sal` of this Hero. The checkouts are then in `~/hero/build/blood_buildmaster`, and are thrown away before each build. Git and the Forge token stay outside. **As root it works in no other way.**
- **Files** are in `$PATH_VAR/blood_buildmaster/builds/<sid>/files`, and the log beside them. A build stays for 7 days. Older ones stay when they are of the newest commit of a watched branch, offered for download, kept by name (`hbuildmaster keep`), or one of the last 2 good or last 2 other builds of the same repository, branch, kind and level.
- **A stop in the middle loses nothing.** What was built here begins again; what runs on a builder goes on there, and is followed again.
- **The files of a program** come from the drop pool of its builder: they are brought here before the build is done, and the build also says their id in the pool. Our router must know that pool. When it has a pool of the same name itself, let it know the other one by a second name (`pool_introduce` with `local_name`), and set `BLOOD_BUILDMASTER_FAR_POOL` to that.
- **A trial** runs in a new container at `hero_system_sal`, on this machine or another. The files are brought into its `/build`; it sees no folder of the machine, and is removed at the end. The setting `BLOOD_BUILDMASTER_TRIAL_HERO` says which Hero: its router key, or `local`.
- **Reading is for everybody whom hero_router lets in; asking for a build is for an admin**, because a build runs the code of others on this machine, as our own user: ask only for repositories that you trust. The Forge token is in no command line, no file and no environment.

## Install it for root

```bash
make release image                                        # image: as an account that may use docker; it says its name
sudo install -m755 target/hbuildmaster ~/hero/bin/hdocs /root/hero/bin/     # hdocs: only for books
# then, in a login shell of root (`sudo su -`):
printf %s blood_build:0.0.28-0.0.29-ui3-rust1.99-ssl-pdf | lab secrets set BLOOD_BUILDMASTER_BUILD_IMAGE
printf %s local | lab secrets set BLOOD_BUILDMASTER_TRIAL_HERO
hbuildmaster --start && hbuildmaster builder-add ledger local
```

The image holds the Blood that `blood_lib` names in `scripts/versions.sh`, and the one before it (`BLOOD_BEFORE`) while repositories still move. `blood` takes the one that `workspace.blood` of a repository names. The window parts of the one before are in `~/.local/blood-ui-<version>`. It also has `poppler-utils`, for the tests that draw a PDF, and OpenSSL (`libssl-dev`); a program linked to it needs `libcrypto.so.3` where it runs. Without Docker, `make image` uses podman; its name then begins with `localhost/`, which has to go before the image is saved for the pool.

After a new version of Blood, of Rust or of the UI libraries in `blood_lib`: `make image` again, set the new name, and give the builders the new one: put `docker save` of it in the pool `hero_builds`, and set `HERO_BUILDER_BLOOD_IMAGE` on them to `<name>@<drop id>` (or change `IMAGE` in `blood.rs` of hero_rust_builder).

A builder must have `rpc_bin.sock` (`hero_rust_builder` `1f4a7bf` has it, `97b3dd1` of 2026-12-24 does not), and its router must let ours in. One without it gives `no answer in 10 s`.

## Groups, channels, locks and the pool

```bash
hbuildmaster tags-defaults                           # the groups that hero_build_master begins with
hbuildmaster tag blood_code/blood_office apps,locks  # the tags of a repository
hbuildmaster tag-build core                          # build all repositories with a tag
hbuildmaster promote development integration --tag apps --dry-run
hbuildmaster locks --tag locks --dry-run             # what is behind
hbuildmaster stats 168                               # how the builds of a week went
hbuildmaster pool                                    # who may write in the drop pool of the builds
```

- **A promotion** goes from `development` to `integration` to `main`, one at a time. First it looks at all repositories: each is merged in a copy of our own, and when one cannot be, none is moved. Then, what others build on first: it is merged, the Hero dependencies in its `Cargo.toml` are pointed at the new channel, its locks follow, and the commit is signed. That very commit is built and tested on a branch of its own (`promotion_<sid>_gate`, gone afterwards), and only then pushed. The first one that fails stops the rest; what was moved before it stays.
- **A lock run** moves `Cargo.lock` to the newest commits of the Hero dependencies. A Blood repository has nothing to move: it is always built with the newest `blood_lib` of its branch. Other versions stay as they are, and a dependency in which only locks changed does not count. It builds and tests, and pushes. One that fails does not stop the others.
- **No push is ever forced.** When a branch moved meanwhile, the Forge refuses it: start it again.
- **It pushes only with a token of its own.** Without `BLOOD_BUILDMASTER_PUSH_TOKEN`, `BLOOD_BUILDMASTER_PUSH_NAME` and `BLOOD_BUILDMASTER_PUSH_EMAIL` only `--dry-run` works. `hbuildmaster push-setup` says what is missing, and gives the public key that signs our commits: register it at that Forge account.
- **No lock run starts by itself**, unless `BLOOD_BUILDMASTER_LOCKS_EVERY_MIN` is set: then the repositories with the tag `locks` get a lock run that often. Leave it off for repositories whose locks the farm moves already.
- **The pool** is the one of our own router, or of the Hero in `BLOOD_BUILDMASTER_POOL_HERO`. That router decides whether we may.

## What it leaves out

The pushes of `blood_code` are built here, and only here since 2027-01-01: the Forge is asked every minute for new commits (`hbuildmaster watch`), the builders (`blood_builder`) do the work, and <https://builds.twin.tf> offers the result. The Rust build master (`hero_build_master`) builds all Rust repositories. It also passes on the whole API of the Forge (users, issues, pull requests), and serves the files of each branch to browsers and to `lab`: that is not here. A promotion here opens no pull request: it pushes, so a branch that only takes pull requests refuses it.

## Work on it

`make check` before a push, `make test-integration` against the service that runs here, and `integration_test/moves.sh` for promotions and locks: that one makes a private repository `test_buildmaster_moves` in your Forge account and deletes it again. The clients of the builder and of the SAL are made from their schemas by `make clients`; a unit test compares every method id.

## Licence

Apache License 2.0, see [LICENSE](LICENSE). Copyright 2026 Incubaid NV, Belgium. What comes from others is in [NOTICE](NOTICE).
