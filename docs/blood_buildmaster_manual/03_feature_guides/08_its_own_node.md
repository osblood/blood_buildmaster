# A Network Node of Its Own

The build master has the network of Hero, mycelium, in its own program. With that it can be reached, and can reach its builders, **without `hero_router` and without the mycelium of the machine**. It is off until you switch it on.

The node has a key of its own. It makes no network interface and needs no rights on the machine.

## Switch It On

```bash
hbuildmaster node on
hbuildmaster --restart
hbuildmaster node            # its key, and who may call it
```

From then on the command line on this machine needs no router either.

Does this machine run mycelium already? Then give it as the first peer, so that calls find their way faster: `hbuildmaster node peer tcp://127.0.0.1:9651`.

## Use It From Another Machine

Only the program is needed there, nothing else of Hero.

1. On your machine: `hbuildmaster node client` shows the key of your command line.
2. On the build master: `hbuildmaster node allow KEY NAME` lets that key read. `node allow-admin` also lets it start and cancel builds, and promote.
3. On your machine, put `at` and the key of the build master before any command:

```bash
hbuildmaster at af76...6b26 builders
hbuildmaster at af76...6b26 log fs01
```

Who is not on the list gets no answer at all, and sees `no answer in time`. A change of the list counts at once, without a restart: `hbuildmaster node deny KEY`.

## Call a Builder Without a Router

This is for a builder that stands alone.

1. On the builder: `hbuilder alone allow KEY`, with the key of the node.
2. On the build master: `hbuildmaster node direct KEY_OF_THE_BUILDER`.

`node no-direct` goes back to the way over the router.

## What Still Needs the Router

- The settings and tokens (`lab secrets`), such as the one that reads the Forge. While the router is down no new commit is found.
- The drop pool: the copies of programs on other machines.
- Builders that do not stand alone.
- The screens in `hnav`, and calls in JSON. The node takes the packed calls of Hero programs only.

## The Files

All are in `$PATH_VAR/blood_buildmaster`, and only their owner can read them.

| File | What |
|---|---|
| `node.key` | The secret key of the node. With another one it is another build master to everybody: keep it |
| `node.json` | Who may call, the builders that it calls itself, and the peers |
| `client.key` | The key of `hbuildmaster at ...` on this machine |
