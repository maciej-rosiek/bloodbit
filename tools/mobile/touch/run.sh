# Plays coins with fingers in a booted simulator where it is installed: `sh tools/mobile/touch/run.sh DEVICE PICTURES`.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
bloodbit=$(cd "$here/../../.." && pwd)
device=$1
mkdir -p "$2" "$bloodbit/.tools/touch"
pictures=$(cd "$2" && pwd)
cd "$bloodbit/.tools/touch"
if [ ! -d xcodegen ]; then
    sh "$bloodbit/tools/fetch.sh" https://github.com/yonaskolb/XcodeGen/releases/download/2.49.1/xcodegen.zip 85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b xcodegen.zip
    unzip -q xcodegen.zip
fi
cp "$here/project.yml" "$here/Touch.swift" .
xcodegen/bin/xcodegen generate --quiet
status=0
TEST_RUNNER_PICTURES="$pictures" xcodebuild test -quiet -project Touch.xcodeproj -scheme Touch -destination "id=$device" -derivedDataPath build || status=1
expect() {
    found=$(swift "$here/words.swift" "$pictures/$1.png") || found=
    echo "$1: $found"
    echo "$found" | grep -qE "$2" || { echo "$1 does not show: $2"; status=1; }
}
expect touch-1-start '[0oO] ?of 12'
expect touch-2-moved '[1-9] ?of 12'
expect touch-3-woken '[1-9] ?of 12'
expect touch-4-turned '[1-9] ?of 12'
expect touch-5-paused 'Settings'
expect touch-6-settings 'Language'
expect touch-7-german 'Sprache'
expect touch-8-again '[0oO] ?von 12'
exit "$status"
