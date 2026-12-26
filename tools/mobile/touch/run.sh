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
began=$(date "+%Y-%m-%d %H:%M:%S")
TEST_RUNNER_PICTURES="$pictures" xcodebuild test -project Touch.xcodeproj -scheme Touch -destination "id=$device" -derivedDataPath build >"$pictures/touch.txt" 2>&1 || status=1
[ "$status" = 0 ] || grep -E 'error:|t = .*(Failure|Assertion)|Unable to|TEST FAILED' "$pictures/touch.txt" | sort -u | head -20
expect() {
    found=$(swift "$here/words.swift" "$pictures/$1.png") || found=
    echo "$1: $found"
    echo "$found" | grep -qE "$2" || { echo "$1 does not show: $2"; status=1; }
}
expect touch-1-start '[0oO] ?of 12'
expect touch-2-moved '[1-9] ?of 12'
found=$(swift "$here/words.swift" "$pictures/touch-2-home.png") || found='of 12'
echo "touch-2-home: $found"
! echo "$found" | grep -qE 'of 12' || { echo "touch-2-home still shows the game, so it does not sleep"; status=1; }
expect touch-3-woken '[1-9] ?of 12'
expect touch-4-turned '[1-9] ?of 12'
expect touch-5-paused 'Settings'
expect touch-6-settings 'Language'
expect touch-7-german 'Sprache'
expect touch-8-again '[0oO] ?von 12'
# The first game sleeps once, so its loudspeaker takes sound two times. The second one only starts.
xcrun simctl spawn "$device" log show --start "$began" --style compact --predicate 'process == "coins" AND eventMessage CONTAINS "bloodbit sound plays"' >"$pictures/sound.txt"
heard=$(grep -oE 'coins\[[0-9]+' "$pictures/sound.txt" | uniq -c | awk '{ printf "%s ", $1 }')
echo "sound began, for each start of the game: ${heard:-never}"
case "$heard" in [2-9]*' '[1-9]*) ;; *) echo "The sound does not come back after sleep, or does not start"; status=1 ;; esac
exit "$status"
