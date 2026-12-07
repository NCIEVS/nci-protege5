#!/bin/sh -e
# Builds the standalone server-administration app from the same Protégé the editor ships (one $TAG
# across every repo), restricted to the admin plugin by the extension allow-list in
# meta-admin-extensions.txt -- no Protégé fork. Usage: ./build-meta.sh <tag> <github-account>
# Tests run by default; pass --skip-tests first to skip them (owlapi's upstream suite is always skipped).
SKIP_TESTS=
if [ "$1" = "--skip-tests" ]; then SKIP_TESTS=-DskipTests=true; shift; fi
NOW=`date +"%m_%d_%Y"`
TAG=$1
TARGET=$2
[ -n "$TAG" ] && [ -n "$TARGET" ] || { echo "usage: $0 [--skip-tests] <tag> <github-account>"; exit 1; }
APP=protege/protege-desktop/target/protege-5.1.2-SNAPSHOT-platform-independent/Protege-5.1.2-SNAPSHOT
rm -Rf meta-admin-app
mkdir meta-admin-app
cd meta-admin-app
# Protégé's build dependencies, in the same order as the editor build (build-ssh.sh).
for r in owlapi binaryowl xmlcatalog owl-rdf-io owl-virtuoso metaproject protege metaproject-admin
do
    echo Building $r ...
    git clone git@github.com:$TARGET/$r.git
    cd $r
    git checkout "$TAG"
    if [ "$r" = owlapi ]; then mvn clean install -DskipTests=true; else mvn clean install $SKIP_TESTS; fi
    cd ..
done
zip -q -d $APP/lib/log4j-core-2.26.1.jar org/apache/logging/log4j/core/lookup/JndiLookup.class
zip -q -d $APP/lib/log4j-core-2.26.1.jar org/apache/logging/log4j/core/appender/db/jdbc/JdbcAppender.class
mkdir -p $APP/plugins
cp ../run-meta-admin.sh $APP/run.sh
cp ../meta-admin-extensions.txt $APP/conf/
cp metaproject/target/metaproject-1.0.3-SNAPSHOT.jar $APP/plugins
cp metaproject-admin/target/metaproject-admin-*-SNAPSHOT.jar $APP/plugins
cp ../meta-admin.sh .
zip -qr meta-admin-app-$NOW.zip protege meta-admin.sh
tar -czf meta-admin-app-$NOW.tar.gz protege meta-admin.sh
