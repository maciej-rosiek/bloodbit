#!/bin/sh
# Tells the version of the sources, and fails when `VERSION` and docs/changes.md do not agree, or when a tag that stands here has another number.
# `sh tools/version.sh names` also looks for public names that the last version had, that are gone, and that docs/changes.md does not name.
set -e
cd "$(dirname "$0")/.."
version=$(tr -d '\r' < packages/bloodbit/parts.blood | sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p')
newest=$(tr -d '\r' < docs/changes.md | sed -n 's/^## \([0-9][0-9.]*\).*/\1/p' | head -1)
[ "$version" = "$newest" ] || { echo "bloodbit.VERSION is $version, and the newest version in docs/changes.md is $newest." >&2; exit 1; }
for tag in $(git tag --points-at HEAD --list 'v[0-9]*' 2>/dev/null); do [ "$tag" = "v$version" ] || { echo "The tag is $tag, and bloodbit.VERSION is $version." >&2; exit 1; }; done
if [ "$1" = names ]; then
    last=$(git tag --merged HEAD --list 'v[0-9]*' --sort=-version:refname | grep -vxF "v$version" | head -1 || true)
    if [ -n "$last" ]; then
        old=$(mktemp -d)
        git archive "$last" packages | tar x -C "$old"
        tools/bit api --against "$old" || { rm -r "$old"; exit 1; }
        rm -r "$old"
    fi
fi
echo "$version"
