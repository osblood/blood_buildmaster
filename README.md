# blood_buildmaster

The build master in Blood: it takes a request for a build, keeps its log and its files, and can try the result in a fresh container.

| What | Where it is built |
|---|---|
| a Blood repository | here, with its own Makefile |
| a book | here, with `hdocs` |
| a Rust repository | on a builder (`hero_builder`), chosen by the room it has |

All calls go over `rpc_bin.sock`, also those to another Hero: hero_router carries them there. There is no HTTP and no JSON in this service.

## Use

```bash
make run                                                  # build, install, start under hero_proc
blood_buildmaster build blood_code/blood_publisher --wait
blood_buildmaster build lhumina_code/hero_system_sal --path docs/hero_system_sal_manual --wait
blood_buildmaster builder-add root <router key>           # a machine that builds Rust
blood_buildmaster build lhumina_code/hero_proxy --kind rust --wait
blood_buildmaster show <sid>                              # the files it left
blood_buildmaster try <sid> '/build/blood_publisher --info'
```

`blood_buildmaster --help` has all of it. Without `--kind` it looks at the repository: `workspace.blood` is Blood, `Cargo.toml` is Rust, and `--path` makes it a book.

## How it works

- **One Blood build and one book at a time here**, each in a folder of its own under `$PATH_VAR/blood_buildmaster/work`. Beside a Blood repository lie `blood_lib`, `blood_oschema` and, for a window, `poraui`, as its Makefile wants them. `lab` is not in the PATH of a build, so a Makefile cannot pull in the real checkouts. It builds with the libraries named in `lib.rev`.
- **Files** are in `$PATH_VAR/blood_buildmaster/builds/<sid>/files`, and the log beside them. Of each repository, branch and kind the last 5 good builds stay, and the last 5 others.
- **A stop in the middle loses nothing.** What was built here begins again; what runs on a builder goes on there, and is followed again.
- **A Rust build** leaves its files in the drop pool of its builder; the build says under which id.
- **A trial** runs in a new container at `hero_system_sal`, on this machine or another. The files are brought into its `/build`; it sees no folder of the machine, and is removed at the end. The setting `BLOOD_BUILDMASTER_TRIAL_HERO` says which Hero: its router key.
- **Reading is for everybody whom hero_router lets in; asking for a build is for an admin**, because a build runs the code of others on this machine, as our own user: ask only for repositories that you trust. The Forge token is in no command line, no file and no environment.

## What it leaves out

The Rust build master (`hero_build_master`) also promotes channels, moves `Cargo.lock` files, copies the Forge, tags, counts and manages the pool. None of that is here: this one builds.

## Work on it

`make check` before a push, `make test-integration` against the service that runs here. The clients of the builder and of the SAL are made from their schemas by `make clients`; a unit test compares every method id.
