#!/bin/sh
# Puts the commits of this checkout on `main`: takes the work of others, checks everything, and pushes only when all is good.
# When the commits touch what paints, it also builds some examples and compares their pictures.
cd "$(dirname "$0")/.."
. tools/env.sh
log="${TMPDIR:-/tmp}/bloodbit-check.$$"
trap 'rm -f "$log"' EXIT
painted=
for _ in 1 2 3 4 5; do
    git fetch -q origin && git rebase -q origin/main || { echo "The rebase stopped: repair the conflicts, then \`git rebase --continue\`, then start this again."; exit 1; }
    sh tools/check.sh > "$log" 2>&1 || { grep -v ": advice" "$log" | tail -40; echo "Not pushed: the check failed."; exit 1; }
    if [ -z "$painted" ] && git diff --name-only origin/main HEAD | grep -qE '^packages/(render|stage|gpu|host|window|bloodbit|engine)/.*\.(blood|glsl|c)$'; then
        sh tools/look.sh coins materials mist paint > "$log" 2>&1 || { grep -v ": advice" "$log" | tail -40; echo "Not pushed: a picture differs. When the new one is right, paint it again with tools/pictures.sh and commit it."; exit 1; }
        painted=yes
    fi
    git push -q origin HEAD:main 2> /dev/null && { echo "pushed $(git log --oneline -1)"; exit 0; }
done
echo "Not pushed: others were faster five times."
exit 1
