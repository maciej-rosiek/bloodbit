#!/bin/sh
# Makes a version of bloodbit from `main`: `sh tools/release.sh 0.2.0`. Needs `gh`.
# Before it: `VERSION` in packages/bloodbit/parts.blood and the heading in docs/changes.md have this number, and are pushed.
# It lets the CI build the C libraries and `tools/bit`, writes their checksums into tools/ready.txt, and pushes the tag. `.github/workflows/release.yml` does the rest.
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
    before=$(gh run list -R $repo -w ready.yml -L 1 --json databaseId -q '.[0].databaseId')
    gh workflow run ready.yml -R $repo --ref main
    run="$before"
    while [ "$run" = "$before" ]; do sleep 5; run=$(gh run list -R $repo -w ready.yml -L 1 --json databaseId -q '.[0].databaseId'); done
    echo "The CI builds the libraries and tools/bit: https://github.com/$repo/actions/runs/$run"
    gh run watch "$run" -R $repo --exit-status --interval 20 > /dev/null || stop "the build failed"
    sh tools/ready.sh lines > .tools/ready.new
fi
if ! cmp -s .tools/ready.new tools/ready.txt; then
    cp .tools/ready.new tools/ready.txt
    git commit -qm "The ready files of $version" tools/ready.txt
    sh tools/push.sh
    [ "$(sh tools/ready.sh lines)" = "$(cat tools/ready.txt)" ] || stop "others changed the sources of the ready files meanwhile; start this again"
fi
git tag -a "v$version" -m "bloodbit $version"
git push -q origin "v$version"
echo "v$version is pushed. The CI makes the release and tries it in new games: https://github.com/$repo/actions/workflows/release.yml"
