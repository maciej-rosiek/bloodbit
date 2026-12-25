#!/bin/sh
# Plays built examples with the validation layer of Vulkan, which finds wrong calls and missing waits: `sh tools/valid.sh [names]`, without names all.
# It needs the layer (Ubuntu: apt install vulkan-validationlayers). A message is a fault of the engine.
cd "$(dirname "$0")/.."
. tools/env.sh
[ $# -gt 0 ] || set -- $(ls examples)
own="$HOME/.blood/vulkan-layers/share/vulkan/explicit_layer.d"
[ ! -d "$own" ] || export VK_ADD_LAYER_PATH="$own"
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation VK_LAYER_VALIDATE_SYNC=1 BLOODBIT_CHECKED=1 BLOODBIT_FRAMES="${BLOODBIT_FRAMES:-60}"
mkdir -p dist/valid
faults=0
for name; do
    [ -x "dist/$name" ] || { echo "$name: build it first (sh tools/build.sh $name)"; faults=1; continue; }
    unset BLOODBIT_HANDS
    [ ! -f "examples/$name/hands.txt" ] || export BLOODBIT_HANDS="examples/$name/hands.txt"
    timeout 300 "dist/$name" > "dist/valid/$name.txt" 2>&1 || { echo "$name: ended with $?"; faults=1; }
    messages=$(grep -cE 'VUID-|SYNC-HAZARD|Validation (Error|Warning)|LAYER_NOT_PRESENT|gpu: ' "dist/valid/$name.txt")
    [ "$messages" = 0 ] || { echo "$name: $messages lines of the validation, see dist/valid/$name.txt"; faults=1; }
done
[ "$faults" = 0 ] && echo "ok: no message for $# examples"
exit "$faults"
