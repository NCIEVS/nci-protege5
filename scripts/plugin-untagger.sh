#!/bin/sh -e
TAG=$1
MSG=$2
TARGET=$3
echo "$MSG"
cd ../../projs
for p in evs-history nci-edit-tab revision-history sparql-query-plugin
do
    cd "$p"
    # Tolerate a tag that was already removed so one miss doesn't strand the rest.
    git tag -d "$TAG" || true
    git push "$TARGET" ":refs/tags/$TAG" || true
    cd ..
done


