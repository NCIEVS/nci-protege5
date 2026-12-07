# Building NCI Protégé (2026-2027 refactor)

How to tag and build the editor client, the Protégé server, the development plugins and the
standalone server-administration ("meta-admin") app. All scripts live in `nci-protege5/scripts`.

## Filesystem layout

The tag scripts find repositories by relative path, so this layout must be kept:

```
~/protege/
├── nci-protege5/                 this repo
│   ├── 2026-2027-refactor/       plans, status and this doc
│   └── scripts/                  run all build/tag scripts from here (see table below)
│       ├── metaproject-admin/    the admin-app build
│       └── nci-protege5/         editor build output (created by build-ssh.sh)
└── projs/                        local clones, each on the branch you want tagged
    ├── owlapi  binaryowl  xmlcatalog  owl-rdf-io  owl-virtuoso
    ├── metaproject  protege  metaproject-admin
    └── evs-history  nci-edit-tab  revision-history  sparql-query-plugin
```

- **Tag scripts** tag your **local** clones in `~/protege/projs` (plus `nci-protege5` itself) and
  push the tag. Only committed work is captured, so commit and push each repo's branch first.
- **Build scripts** don't use `projs`. They clone fresh copies over SSH from
  `git@github.com:<account>/<repo>.git`, check out the tag, and build into a working folder they
  delete and recreate each run. An SSH key with GitHub access is required.
- Folder names must match the repo names above.

## Release sequence

| Step | Run from | Command |
|---|---|---|
| 1. Tag Protégé and its dependencies | `scripts/` | `./tagger.sh <tag> "<message>" <remote>` |
| 2. Build editor client + server | `scripts/` | `./build-ssh.sh <tag> <github-account>` |
| 3. Tag the development plugins | `scripts/` | `./plugin-tagger.sh <plugin-tag> "<message>" <remote>` |
| 4. Build plugins into the client | `scripts/` | `./plugins-build.sh <plugin-tag> <github-account>` |
| 5. Build the admin app | `scripts/metaproject-admin/` | `./build-meta.sh <tag> <github-account>` |

The build scripts (steps 2, 4 and 5) run each repo's unit tests and stop on a failure. Pass
`--skip-tests` as the first argument to skip them, e.g. `./build-ssh.sh --skip-tests <tag> <github-account>`.
The owlapi fork's upstream suite is always skipped. xmlcatalog's `IRIMapperTest` fetches pizza.owl
from protege.stanford.edu, so a tested build needs network access (it already needs it to clone).

`<remote>` is the git remote to push tags to (e.g. `origin`); `<github-account>` is the GitHub
account to clone from (e.g. `ncievs`). `untagger.sh` and `plugin-untagger.sh` take the same
arguments and delete a tag locally and on the remote.

**Step 1** tags `binaryowl`, `xmlcatalog`, `owlapi`, `owl-rdf-io`, `owl-virtuoso`, `protege`,
`metaproject`, `metaproject-admin` and `nci-protege5`. Steps 2 and 5 both build from this one tag,
so the editor, server and admin app are always the same Protégé.

**Step 2** writes `scripts/nci-protege5/`: the client under `protege/protege-desktop/target/...`,
the server under `protege-server/target/server-distribution`, plus `nci-protege5-<date>.zip` and
`.tar.gz`.

**Step 4** must run after step 2, from the same `scripts/` folder. It copies each plugin jar into
the client's `plugins/` folder, then rebuilds the existing zip and tar.gz so they include them.

**Step 5** writes `scripts/metaproject-admin/meta-admin-app/`, including
`meta-admin-app-<date>.zip` and `.tar.gz`. Run it with `./meta-admin.sh`.

## Startup scripts

Step 2 replaces the stock launchers in the built client and server with NCI ones, so a build starts
with the same JVM settings as the Eclipse `editor` and `protege-server` launchers:

| Script in `scripts/` | Installed as | Key settings |
|---|---|---|
| `run-editor.sh` | the client's `run.sh` | `-Xmx12000M`, `-Dnci.lazyHierarchy=true` |
| `run-server-dist.sh` | the server's `run.sh` and `run-background.sh` | `-Xmx18000M`, `-Dorg.protege.owl.server.update_triplestore=true`, `-Dnci.classify.timers=true`, `-Dclient.server.comm.level=debug`, `-Dprotege.logging.level=error` |

Two of these settings are required, not tuning:

- **`nci.lazyHierarchy=true` (client).** Without it the client runs the in-memory model: the class
  tree shows codes instead of labels until each class is clicked, and the Reasoner menu classifies
  only the classes browsed so far.
- **`update_triplestore=true` (server).** Without it the server doesn't write commits to Virtuoso,
  so lazy clients never see them.

`run-server-dist.sh` runs in the foreground as `run.sh` and detaches (`nohup`, output to
`console.txt`) when invoked as `run-background.sh`. The stock `run-background.sh` had SSL keystore
options with a placeholder password; they're not carried over, so add them back if a deployment
serves HTTPS directly.

`run-protege.sh` and `run-server.sh` go at the top of the zip and tar.gz; each changes into the
client or server folder and runs its `run.sh`.

To change a setting, edit the script in `scripts/` and keep the matching Eclipse launcher in step.

## Development plugins: capturing current state

`evs-history`, `nci-edit-tab`, `revision-history` and `sparql-query-plugin` are under active
development for the refactor and depend on the `5.0.0-devN` Protégé. Steps 3–4 exist to **capture
the current state of those plugins and package it into a dev-tier build**. They are not a plugin
release:

- Nothing is published to the plugin auto-update site, so existing production clients never see or
  download these builds.
- The plugin tag just pins a commit in each plugin repo. Each repo can be on its own branch
  (`sparql-query-plugin` is on `virtuoso`; the others are on `2026-2027-refactor`); the tag goes
  on whatever is checked out, so commit and push first.
- Once the plugins are stable, real releases can go back through the normal update site.

## Why nci-curator and lucene-search-tab are Protégé modules

The classifier (`nci-curator`) and the Lucene search component (`lucene-search-tab`) are used on
**both** sides: the client loads them as plugins, and the server runs their classifier and
index-builder entry points. They were separate projects: clients received them through the plugin
auto-updater, while the server got them through a separate manual step. So a client could
auto-update one of them ahead of the server and break the data both sides rely on (the search
index and the classifier's inferred graph).

They now build as modules of the Protégé build, from the same tag, and are packaged into both the
client's `plugins/` and the server's `lib/`. Client and server always run identical code, and the
auto-update path for them is retired. A change to either one means rebuilding the client, and the
server too if it touches what the two sides exchange.

## The admin app

The admin app is the **same Protégé distribution** as the editor, not a fork. Its launcher passes
`-Dprotege.extensions.allow=conf/meta-admin-extensions.txt`. That file
(`scripts/metaproject-admin/meta-admin-extensions.txt`) lists the extensions to load; everything
else is suppressed, leaving the Server Administration tab, the Server menu and a trimmed File menu.
An entry ending in `.*` allows a whole plugin, so new `metaproject-admin` views need no list edit.
Without the property, as in the editor, nothing is filtered.

When the list is active, Protégé also skips the plugin update check at startup, turns off the
Preferences dialog, and makes tabs non-closable.

If the admin app shows the full editor's tabs, the Protégé it was built from lacks allow-list
support: check that the startup log has `Extension allow-list ... in effect`.
