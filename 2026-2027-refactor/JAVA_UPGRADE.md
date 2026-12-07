# Moving NCI Protégé off Java 8: assessment (2026-12-07)

Everything we build and run targets Java 8: the editor client, the server, the admin app and all
plugins. This document looks at what it would take to move to a current long-term-support Java (11,
17 or 21), what blocks it, and a suggested order. It's based on a scan of all our repositories plus
spot checks of the findings that matter. Nothing has been tried on a newer JVM yet, so the risks
below are what the code and versions show, not test results.

## Why move, and why there's no emergency

- **Java 8 is still supported.** Azul (the Zulu JDK we use) and Oracle both publish Java 8 updates
  well into the decade, around 2030. Staying on 8 is safe for now.
- **The real cost of staying is in libraries.** Current releases of RDF4J, Lucene, Guava, Jackson,
  Undertow and others require Java 11 or 17. While we're on 8, the third-party upgrades (item 2)
  are capped at old releases, and that gap keeps widening.
- **Java 17 and 21 also bring** better garbage collectors for large heaps (our server runs with
  18 GB), lower memory use and faster startup. These are welcome, but not the main reason.

## What we found

### Our own code is nearly clean

The usual Java 9+ breakages are absent from our source: no JAXB, JAX-WS, CORBA or Nashorn; no
`sun.*` or `com.sun.*` internals (`com.sun.net.httpserver`, used only in tests, is fine); no Apple
`eawt`; no `SecurityManager`; no Java-version string parsing.

There is **one real problem**, in the editor's startup:

- **Plugin loading uses a Java 8-only trick.** At startup, `ProtegeApplication` calls
  `JPFUtil.setClasspathForPlugins()`, which adds each plugin jar to the classpath by casting the
  system class loader to `URLClassLoader` and calling its private `addURL` method
  ([JPFUtil.java](../../projs/protege/protege-editor-core/src/main/java/org/protege/editor/core/plugin/JPFUtil.java)).
  From Java 9 on, the system class loader is no longer a `URLClassLoader`, so the cast fails.
  The error is caught and logged for each plugin jar. Whether the plugins still load through the
  OSGi framework, or go missing, has to be tested; either way the code needs replacing.
- **The fix is small to medium.** Plugin jars at startup can go on the launch classpath instead.
  The client's `run.sh` already has a `/plugins/*` entry, but it's an absolute path, probably meant
  to be `plugins/*`. Plugins installed while the editor is running would need a small class loader
  of our own. The same call is made after the plugin installer runs.

### The plugin framework is old

- **The editor runs Apache Felix 4.4.1** (2014), which predates Java 9. Current Felix (7.x)
  supports modern Java. Felix 4 may start on 11, but it's untested, and Felix was already on the
  item 2 list.
- **Felix's configuration** delegates `sun.*` and `com.sun.*` packages to the JDK
  (`protege-desktop/src/main/felix/conf/config.xml`). That's harmless on newer Java, since our code
  doesn't use them, but it can be tidied up.

### Libraries

| Library | Version | Newer Java concern |
|---|---|---|
| **Guice** | 4.0 (server login handler only) | Known to fail on Java 17+ without JVM `--add-opens` flags; fixed in Guice 5.1+. On Java 11 it only warns. |
| **Undertow / XNIO** (server HTTP) | 1.3.4 / 3.3.2 (2015) | Untested on 11+. Upgrading to Undertow 2.x is planned under item 2 anyway. |
| **RDF4J** | 2.3.2 | Runs on Java 8. Releases 4.x and later need Java 11, so it's the clearest case of Java 8 capping an upgrade. Our Virtuoso read and write code uses it. |
| **Lucene** | 7.1.0 | Should run on 11 and 17 (to be tested). Lucene 9+ needs Java 11, and an upgrade means rebuilding server search indexes. |
| Guava, Jackson, slf4j/logback, okhttp, gson, commons-* | various, 2015–2018 | No known problems on newer Java; upgrades are routine once on 11+. |
| log4j | 2.26.1 | Current. |

### Build tooling

- **Every module compiles with `source`/`target` 1.8.** `sparql-query-plugin` has Java 11
  properties, but its compiler plugin overrides them, and it actually builds Java 8 classes. That
  should be made consistent.
- **The OSGi bundle plugin** (`maven-bundle-plugin` 3.0–3.5, which uses bnd) can't analyse class
  files built for newer Java. It has to be upgraded in every bundle repo when we raise the compile
  level, but not before.
- **Test runners:** `protege-editor-owl` pins surefire 2.14, and other repos use 2.22 or Maven's
  default. Those should be aligned on a current surefire.
- **Our tools:** the Eclipse launchers, the build machines, and every editor and server machine
  run Zulu 8 today. Each needs the new JDK installed. The startup scripts run whatever `java` is on
  the path.

## Suggested route

Three stages, each releasable on its own, so we can stop at any point:

1. **Run today's Java 8 build on a newer JVM.** Change nothing in the compile settings; just run
   the client, server, admin app and test suites under JDK 11, then 17. Fix what breaks:
   - plugin loading (the `JPFUtil` trick);
   - Felix, upgrading it if it doesn't start;
   - Guice on 17;
   - anything Undertow turns up.

   Java 8 bytecode runs on newer JVMs, so this stage finds the runtime problems without touching
   the build. If it goes cleanly, editors could run on 17 while we still build for 8.
2. **Raise the compile level.** Move to `--release 11` or `--release 17` across all repos.
   Upgrade the bundle plugin and the other Maven plugins at the same time, and drop Java 8 from the
   build machines.
3. **Do the library upgrades that need newer Java.** These come from the item 2 list: RDF4J,
   Lucene, Undertow, Guava and Jackson. Each is its own change, with the test suites we now have as
   the safety net.

**Which version?** Aim for 17. It's the most common target for current libraries and is supported
for years to come. Java 21 changes little for us over 17, and going from 17 to 21 later is a small
step. Java 11 makes sense only as an intermediate checkpoint in stage 1.

## How hard is it?

**Moderate, not a rewrite.** The risk sits in a few places: plugin loading, the Felix version, the
build plugins, and the server's HTTP and login libraries. Our own source is in good shape, and
there's now a test suite to catch regressions. Stage 1 is the cheapest way to measure it: a few
experiments on a newer JVM will turn most of this document's "untested" entries into facts.

The largest ongoing cost isn't the JVM itself but the library upgrades it unlocks, especially RDF4J
and Lucene. Those are worth doing anyway, and are planned under item 2.

## Related

- Third-party dependency inventory: item 2 in the [12/07 status report](status/STATUS_2026-12-07.md).
- OWL API module trim (item 1): independent of the Java version. It can be done before or after.
