#!/bin/sh
# Names the state of all that the web page of an example comes from: `sh tools/page-version.sh NAME`. The same answer means the same page.
# That is the example, each package that it uses, and what `tools/bit web` itself does. Tests do not count.
cd "$(dirname "$0")/.." || exit 1
[ -d "examples/$1" ] || { echo "There is no example $1." >&2; exit 1; }
used=" examples/$1 packages/web packages/bloodbit "
new="$used"
while [ -n "$new" ]; do
    names=$(for folder in $new; do echo "$folder/package.blood"; done | xargs cat | grep -o 'Dep { name: "[a-z_0-9]*"' | cut -d'"' -f2 | sort -u)
    new=
    for name in $names; do
        for folder in "packages/$name" "examples/$name"; do
            case "$used" in *" $folder "*) continue ;; esac
            [ -f "$folder/package.blood" ] && { used="$used$folder "; new="$new $folder"; }
        done
    done
done
state=$(git ls-tree -r HEAD -- $used assets package.lock tools/setup.sh packages/bit/web.blood packages/bit/page.blood packages/bit/naga.blood packages/bit/copy.blood) || exit 1
echo "$state" | grep -v '_tests\.blood$' | sort | git hash-object --stdin
