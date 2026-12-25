#!/bin/sh
# Puts the commits of this checkout on `main`: takes the work of others, checks everything, and pushes only when all is good.
cd "$(dirname "$0")/.."
. tools/env.sh
log="${TMPDIR:-/tmp}/bloodbit-check.$$"
trap 'rm -f "$log"' EXIT
for _ in 1 2 3 4 5; do
    git fetch -q origin && git rebase -q origin/main || { echo "The rebase stopped: repair the conflicts, then \`git rebase --continue\`, then start this again."; exit 1; }
    sh tools/check.sh > "$log" 2>&1 || { grep -v ": advice" "$log" | tail -40; echo "Not pushed: the check failed."; exit 1; }
    git push -q origin HEAD:main 2> /dev/null && { echo "pushed $(git log --oneline -1)"; exit 0; }
done
echo "Not pushed: others were faster five times."
exit 1
