#!/bin/sh -e
# Tags every repo the editor (build-ssh.sh) and admin-app (build-meta.sh) builds check out at one $TAG.
TAG=$1
MSG=$2
TARGET=$3
echo "$MSG"
cd ../../projs
for r in binaryowl xmlcatalog owlapi owl-rdf-io owl-virtuoso protege metaproject metaproject-admin ../nci-protege5
do
    cd "$r"
    git tag -a "$TAG" -m "$MSG"
    git push "$TARGET" "$TAG"
    cd - > /dev/null
done
