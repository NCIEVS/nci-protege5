#!/bin/sh -e
TAG=$1
MSG=$2
TARGET=$3
echo "$MSG"
cd ../../projs
for p in evs-history nci-edit-tab revision-history sparql-query-plugin
do
    cd "$p"
    git tag -a "$TAG" -m "$MSG"
    git push "$TARGET" "$TAG"
    cd ..
done



