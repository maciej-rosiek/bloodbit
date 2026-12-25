# Finds Blood, Clang and glslang for the other scripts: on the PATH or in ~/.blood.
export PATH="$HOME/.blood/bin:$HOME/.blood/glslang-bin/bin:$PATH:$HOME/.blood/cmake/bin:$HOME/.blood/ninja/bin"
if [ -z "$BLOOD_CC" ] && [ -x "$HOME/.blood/cc/clang" ]; then export BLOOD_CC="$HOME/.blood/cc/clang"; fi
missing=""
command -v blood >/dev/null || missing="$missing blood (https://blood-lang.org)"
[ -n "$BLOOD_CC" ] || command -v clang >/dev/null || missing="$missing clang"
command -v glslang >/dev/null || missing="$missing glslang"
if [ -n "$missing" ]; then echo "Install first:$missing" >&2; exit 1; fi
