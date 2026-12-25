#!/bin/sh
# Puts examples online at https://bloodbit.maciej-rosiek.workers.dev: `sh tools/publish.sh` takes those that are new or changed, `sh tools/publish.sh cube coins` these, and `sh tools/publish.sh all` all, for a change of the engine.
# Builds their pages, plays each in a browser, puts them into the site of the release `site`, starts the deployment and plays one page from the net.
# `git config bloodbit.deploy COMMAND` names the command that starts the deployment. Commit first: a page says from which version it is.
set -e
cd "$(dirname "$0")/.."
SITE=https://bloodbit.maciej-rosiek.workers.dev
from=$(date +%s)
deploy=$(git config bloodbit.deploy) || { echo "Name the deployment first: git config bloodbit.deploy COMMAND" >&2; exit 1; }
git diff --quiet HEAD -- packages examples || { echo "Commit first." >&2; exit 1; }

changed() {
    for name in $(ls examples); do
        online=$(curl -sf "$SITE/$name/version.txt" | cut -d ' ' -f 1) || online=""
        [ "$online" = "$(git rev-parse "HEAD:examples/$name")" ] || echo "$name"
    done
}

play() {
    node tools/browser.mjs "$@" || { echo "Once more, without the graphics card."; node tools/browser.mjs "$@" --software; }
}

[ "$1" != all ] || set -- $(ls examples)
[ $# -gt 0 ] || set -- $(changed)
[ $# -gt 0 ] || { echo "All examples are online."; exit 0; }
echo "To publish: $*"
sh tools/web.sh "$@"
mkdir -p dist/published
for name; do play "dist/$name-web" --hands "examples/$name/hands.txt" --picture "dist/published/$name.png"; done
python3 tools/compare.py dist/published "$@"

[ ! -e dist/site ] || rm -r dist/site
rm -f dist/site.zip
gh release download site -p site.zip -D dist
python3 -m zipfile -e dist/site.zip dist/site
node tools/site.mjs "$@"
rm dist/site.zip
(cd dist/site && python3 -m zipfile -c ../site.zip ./*)
gh release upload site dist/site.zip --clobber
sh -c "$deploy"
for name; do last=$name; done
until curl -sf "$SITE/$last/version.txt" | cmp -s - "dist/site/$last/version.txt"; do
    [ $(($(date +%s) - from)) -lt 1200 ] || { echo "The site did not change." >&2; exit 1; }
    sleep 5
done
play "$SITE/$last/" --hands "examples/$last/hands.txt" --picture "dist/published/$last.png"
python3 tools/compare.py dist/published "$last"
echo "Online after $(($(date +%s) - from)) s: $*"
