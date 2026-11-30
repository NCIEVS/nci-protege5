#!/bin/sh -e
TAG=$1
MSG=$2
TARGET=$3
echo "$MSG"
cd ../../projs
for r in binaryowl xmlcatalog owlapi owl-rdf-io owl-virtuoso protege metaproject metaproject-admin ../nci-protege5
do
    cd "$r"
    # Tolerate a tag that was already removed so one miss doesn't strand the rest.
    git tag -d "$TAG" || true
    git push "$TARGET" ":refs/tags/$TAG" || true
    cd - > /dev/null
done
