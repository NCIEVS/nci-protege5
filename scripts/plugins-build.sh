#!/bin/sh -e
# Tests run by default; pass --skip-tests first to skip them (owlapi's upstream suite is always skipped).
SKIP_TESTS=
if [ "$1" = "--skip-tests" ]; then SKIP_TESTS=-DskipTests=true; shift; fi
NOW=`date +"%m_%d_%Y"`
TAG=$1
TARGET=$2
cd nci-protege5


for p in revision-history sparql-query-plugin evs-history nci-edit-tab
do
    echo Building $p ...
    git clone git@github.com:$TARGET/$p.git
    cd $p
    git checkout "$TAG"
    mvn clean install $SKIP_TESTS
    cp target/$p*SNAPSHOT.jar ../protege/protege-desktop/target/protege-5.1.2-SNAPSHOT-platform-independent/Protege-5.1.2-SNAPSHOT/plugins
    cd ..
done

# build-ssh.sh archives the client before these plugins exist; rebuild any existing archives so they include them.
for z in nci-protege5-*.zip
do
    [ -f "$z" ] || continue
    echo Repackaging $z ...
    rm "$z"
    zip -qr "$z" protege run-server.sh run-protege.sh
done
for t in nci-protege5-*.tar.gz
do
    [ -f "$t" ] || continue
    echo Repackaging $t ...
    tar -czf "$t" protege run-server.sh run-protege.sh
done






