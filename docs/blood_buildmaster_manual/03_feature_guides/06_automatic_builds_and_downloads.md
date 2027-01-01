# Automatic Builds and Downloads

**Each new commit on `development`, `integration` or `main` is built and tested by itself, and the newest good programs of each branch are on one web address, for `curl`.** Nobody has to start anything.

## Get the newest programs

```bash
curl -fsSL https://builds.twin.tf/latest/install.sh | sh -s -- hnav hlab
```

This installs `hnav` and `hlab` in `~/hero/bin`, or brings them up to date. It checks the checksum of each, and leaves one alone that is the newest already. It needs only `curl`.

| You want | Put after `sh -s --` |
|---|---|
| a list of what there is | nothing |
| the programs of another branch | `--branch main hnav` |
| another folder | `--to /usr/local/bin hnav` |

## The addresses

They are always made in the same way, so you can write one without looking it up:

| Address, after `https://builds.twin.tf/` | Is |
|---|---|
| `latest/<branch>/<platform>/<program>` | the newest good program, of whatever repository |
| `latest/<branch>/<platform>/SHA256SUMS` | the checksums, for `sha256sum -c` |
| `sha256/<hash>`, and `.zst` | one program by its SHA-256, also an older one. It is not in any list: you must know the hash |
| `latest/<branch>/<platform>/VERSIONS` | program, repository and commit, one on a line |
| `<owner>/<repo>/<branch>/<platform>/<program>` | the same program by its repository |
| any program with `.zst` behind it | the same file packed: a third of the size |

**A build that somebody needs can be kept.** Old builds are cleaned up after some time. A program that is named by its hash, such as an app on a ledger, must stay: `keep HASH WHO` says so, `kept` shows what is kept and for whom, and `unkeep SID` ends it. A kept build cannot be removed by hand either.

A folder, with a `/` at its end, gives the names in it, so a browser works too. A platform is `linux-x86_64`, `linux-arm64` or `macos-arm64`.

```bash
curl -fsSLO https://builds.twin.tf/latest/development/linux-x86_64/hnav && chmod +x hnav
```

- The programs in a folder are always of **one build**, the newest that went well. A build that fails changes nothing: the good one before it stays.
- A download that began goes on with the same version when a newer one comes meanwhile. The `ETag` is the checksum, so `curl --etag-compare` asks for a file only when it changed.
- Do two repositories have a program of the same name? Then `latest` has that of the first repository in order of name, always the same one.
- **The programs of a repository that is not public are not there**, unless you open them. You see them in the app, and get them with `hbuildmaster fetch`.

## Give the programs, and not the code

Somebody may use an app before its code is public. Keep the repository private on the Forge, and open only its programs:

```bash
hbuildmaster open blood_code/blood_ledger    # everybody may download its programs
hbuildmaster open                            # which are opened
hbuildmaster close blood_code/blood_ledger   # no more, unless the repository is public
```

- It goes by one repository at a time. A whole account cannot be opened, because that would also open what comes in it later.
- What people can see is the program, its version, and the name and commit of the repository. They do not see code, logs or books.
- Open it **before** you make the repository private. Then no download stops in between.
- The builders need a token that may read it: `FORGE_TOKEN_BUILD`.

## Say what is watched

In the app: **Repositories**, then **What is watched**. Or:

```bash
hbuildmaster watch                          # what is watched, and what went wrong at the last look
hbuildmaster watch blood_code               # all repositories of an account
hbuildmaster watch lhumina_code/hero_proxy --branch main --no-tests
hbuildmaster watch blood_code --also macos-arm64      # programs for a Mac too; - for no more
hbuildmaster unwatch lhumina_code/hero_proxy
hbuildmaster branches                       # of each branch: its newest commit, its build and its tests
```

The Forge is asked every minute. It needs no webhook, so this works on a machine that the Forge cannot reach. A commit that comes while an older one of the same branch still waits takes its place. For a Mac there has to be a `blood_builder` on a Mac on the list; until then such builds wait. **Watch only what you trust: a build runs the code of the repository.**

A change in `blood_lib` builds `blood_lib`. It does not build the programs that use it: those take it with their own next commit, or with `tag-build`.

## Where the files are

| Place | How long |
|---|---|
| the disk of the master | while a build is kept. From here they are downloaded |
| the drop pool, on as many machines as the pool says | the same. When a file is lost here, it comes back from there within the hour |

A build is kept for a week. Always kept are the builds to download, those of the newest commit of a branch, and the last two good and two bad ones of each branch.

## Put it on a name of your own

The files are the domain `vfs` of this service, and `blood_proxy` shows them. One door, and the address as a setting:

```bash
printf %s https://builds.example.com | lab secrets set BLOOD_BUILDMASTER_ADDRESS
hbuildmaster --restart
curl -sS --unix-socket ~/hero/var/sockets/local/hero_router/rpc.sock http://x/local/blood_proxy/api/proxy/rpc \
  -H 'content-type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"domain_add","params":{"params":{"domain":"builds.example.com","target_type":"vfs","target":"blood_buildmaster"}}}'
```

Without that setting there is no `install.sh`. The same door can be opened as a WebDAV folder, only to read.
