#!/bin/sh
# Downloads a file and checks it: `sh tools/fetch.sh URL SHA256 FILE`.
set -e
curl -fsSL --retry 3 -o "$3" "$1"
if command -v sha256sum >/dev/null; then found=$(sha256sum "$3"); else found=$(shasum -a 256 "$3"); fi
[ "${found%% *}" = "$2" ] || { rm "$3"; echo "$1 has not the expected SHA-256" >&2; exit 1; }
