#!/bin/sh
# Opens an example in a real window and shakes it: other sizes, the whole screen, small and back, some hundred times: `sh tools/shake.sh NAME [FRAMES]`.
# It takes the display that there is; `sh tools/hidden.sh sh tools/shake.sh NAME` is a hidden one.
set -e
cd "$(dirname "$0")/.."
frames="${2:-1000}"
hand="$(mktemp)"
trap 'rm "$hand"' EXIT
awk -v last="$frames" 'BEGIN {
    srand(3)
    for (at = 10; at < last - 30; at += 1 + int(rand() * 4)) {
        what = rand()
        if (what < 0.7) print at, "resize", 1 + int(rand() * 1900), 1 + int(rand() * 1000)
        else print at, what < 0.8 ? "full" : what < 0.9 ? "framed" : what < 0.95 ? "small" : "back"
    }
    print last - 30, "back"
    print last - 29, "framed"
    print last - 28, "resize 1280 720"
}' > "$hand"
BLOODBIT_WINDOW=1 BLOODBIT_FRAMES="$frames" BLOODBIT_HANDS="$hand" "dist/$1"
echo "$1 lived through $(wc -l < "$hand") changes of its window."
