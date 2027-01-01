# Connect to the Build Master

**To download apps you need only `https://builds.twin.tf`. For everything else you go through `hero_router`.** The build master has no network node and no key of its own: its address is the key of the router of its Hero.

| You want | Use | Access |
|---|---|---|
| Download an app, or see the newest version | `https://builds.twin.tf` | none |
| Commands, on the machine of the build master | `hbuildmaster ...` | the account that runs the Hero |
| The app Builds, from another Hero | `hnav NAME:blood_buildmaster/builds` | a grant |
| Calls from another Hero | your own `hero_router` | a grant |

## Download

```bash
curl -fsSL https://builds.twin.tf/latest/install.sh | sh -s -- hnav
curl -fsS https://builds.twin.tf/latest/development/linux-x86_64/VERSIONS
```

`hlab` and the apps that update themselves use this address too. The setting `HERO_BUILDS_URL` in the environment names another build master.

## From Another Hero

1. **There:** let the key of your router in. This gives reading:

```bash
hrouter call hero_router remoting access_grant_set '{"data":{"subject":"<key of your router>","admin":false,"access":[{"service":"blood_buildmaster","domain":"*","method":"*"}]}}'
```

2. **Here:** give the router of the build master a name:

```bash
hrouter call hero_router remoting remote_router_set '{"data":{"pubkey":"<key of its router>","name":"builds"}}'
```

3. **Here:** call it, with that name in the address:

```bash
curl -sS --unix-socket ~/hero/var/sockets/local/hero_router/rpc.sock \
  http://localhost/builds/blood_buildmaster/api/builders/rpc \
  -H 'content-type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"builder_list","params":{}}'
```

The key of a router: `hrouter call hero_router mycelium node_status '{}'`, the field `node_pubkey`.

**Starting a build, a promotion or a lock update is for an admin.** A grant with `"admin":true` opens that whole Hero, not only the build master: give it only to a Hero of your own.

The command `hbuildmaster` talks to the build master of its own machine only.

## The Builders

The build master calls each builder through its router too: `hbuildmaster builder-add NAME KEY blood_builder`. A builder that stands alone has a key of its own. It must let in the key of the **router** of the build master: `hbuilder alone allow KEY`.

## When It Fails

| You see | Do this |
|---|---|
| `your key has no access to blood_buildmaster/...` | step 1, on the Hero of the build master |
| `only for an admin` | reading works; this call needs an admin |
| `does not know this command`, for `node` or `at` | these are gone since 2027-01-01: use the ways above |
