#!/bin/sh
# Makes a version of bloodbit from `main`: `sh tools/release.sh 0.2.0`. Needs `gh`.
# Before it: `VERSION` in packages/bloodbit/parts.blood and the heading in docs/changes.md have this number, and are pushed.
# It lets the CI build the C libraries and `tools/bit`, writes their checksums into tools/ready.txt, and pushes the tag. `.github/workflows/release.yml` does the rest.
# The tag stands one commit beside `main`: others may push meanwhile, and the version keeps the sources that its files are built from.
set -e
cd "$(dirname "$0")/.."
version="$1"
repo=anything-that-has-blood/bloodbit
stop() { echo "No version made: $1" >&2; exit 1; }
[ -n "$version" ] || stop "give its number, such as 0.2.0"
[ -z "$(git status --porcelain)" ] || stop "there are changes without a commit"
git fetch -q --tags origin
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || stop "this is not the newest main"
[ "$(sh tools/version.sh)" = "$version" ] || stop "the sources say $(sh tools/version.sh)"
! git rev-parse -q --verify "v$version" > /dev/null || stop "v$version is there already"
sh tools/version.sh names
if ! sh tools/ready.sh lines > .tools/ready.new 2>/dev/null; then
    git push -q origin "HEAD:refs/heads/release-$version"
    gh workflow run ready.yml -R $repo --ref "release-$version"
    run=
    while [ -z "$run" ]; do sleep 5; run=$(gh run list -R $repo -w ready.yml -b "release-$version" -L 1 --json databaseId -q '.[0].databaseId'); done
    echo "The CI builds the libraries and tools/bit: https://github.com/$repo/actions/runs/$run"
    gh run watch "$run" -R $repo --exit-status --interval 20 > /dev/null || { git push -q origin --delete "release-$version"; stop "the build failed"; }
    git push -q origin --delete "release-$version"
    sh tools/ready.sh lines > .tools/ready.new
fi
if ! cmp -s .tools/ready.new tools/ready.txt; then
    cp .tools/ready.new tools/ready.txt
    git commit -qm "The ready files of $version" tools/ready.txt
fi
git tag -a "v$version" -m "bloodbit $version"
git push -q origin "v$version"
sh tools/push.sh
echo "v$version is pushed. The CI makes the release and tries it in new games: https://github.com/$repo/actions/workflows/release.yml"
