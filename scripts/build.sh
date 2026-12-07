#!/bin/sh -e
# Tests run by default; pass --skip-tests first to skip them (owlapi's upstream suite is always skipped).
SKIP_TESTS=
if [ "$1" = "--skip-tests" ]; then SKIP_TESTS=-DskipTests=true; shift; fi
NOW=`date +"%m_%d_%Y"`
TAG=$1
TARGET=$2
rm -Rf nci-protege5
mkdir nci-protege5
cd nci-protege5
mkdir protege-server
mkdir protege-server/target
mkdir protege-server/target/server-distribution
git clone https://github.com/$TARGET/owlapi.git
cd owlapi
git checkout $TAG
mvn clean install -DskipTests=true
cd ..
git clone https://github.com/$TARGET/binaryowl.git
cd binaryowl
git checkout $TAG
mvn clean install $SKIP_TESTS
cd ..
git clone https://github.com/$TARGET/xmlcatalog.git
cd xmlcatalog
git checkout $TAG
mvn clean install $SKIP_TESTS
cd ..
git clone https://github.com/$TARGET/owl-rdf-io.git
cd owl-rdf-io
git checkout $TAG
mvn clean install $SKIP_TESTS
cd ..
git clone https://github.com/$TARGET/owl-virtuoso.git
cd owl-virtuoso
git checkout $TAG
mvn clean install $SKIP_TESTS
cd ..
git clone https://github.com/$TARGET/metaproject.git
cd metaproject
git checkout $TAG
mvn clean install $SKIP_TESTS
cd ..
git clone https://github.com/$TARGET/protege.git
cd protege
git checkout $TAG
mvn clean install $SKIP_TESTS
zip -q -d protege-desktop/target/protege-5.1.2-SNAPSHOT-platform-independent/Protege-5.1.2-SNAPSHOT/lib/log4j-core-2.26.1.jar org/apache/logging/log4j/core/lookup/JndiLookup.class
zip -q -d protege-desktop/target/protege-5.1.2-SNAPSHOT-platform-independent/Protege-5.1.2-SNAPSHOT/lib/log4j-core-2.26.1.jar org/apache/logging/log4j/core/appender/db/jdbc/JdbcAppender.class
mkdir protege-desktop/target/protege-5.1.2-SNAPSHOT-platform-independent/Protege-5.1.2-SNAPSHOT/plugins
cp ../../run-editor.sh protege-desktop/target/protege-5.1.2-SNAPSHOT-platform-independent/Protege-5.1.2-SNAPSHOT/run.sh
cd protege-editor-owl/target/server-distribution
zip -q -d server/lib/log4j-core-2.26.1.jar org/apache/logging/log4j/core/lookup/JndiLookup.class
zip -q -d server/lib/log4j-core-2.26.1.jar org/apache/logging/log4j/core/appender/db/jdbc/JdbcAppender.class
cp ../../../../../run-server-dist.sh server/run.sh
cp ../../../../../run-server-dist.sh server/run-background.sh
cp -R server ../../../../protege-server/target/server-distribution
cd ../../..
cp ../metaproject/target/metaproject-1.0.3-SNAPSHOT.jar ../protege/protege-desktop/target/protege-5.1.2-SNAPSHOT-platform-independent/Protege-5.1.2-SNAPSHOT/plugins
cd ../
cp ../run-protege.sh .
cp ../run-server.sh .
zip -r nci-protege5-$NOW.zip protege run-server.sh run-protege.sh
tar -cvzf nci-protege5-$NOW.tar.gz protege run-server.sh run-protege.sh
## rm -r $HOME/.m2/repository/org/apache/struts

