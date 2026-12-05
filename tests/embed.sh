#!/usr/bin/env bash
# The runtime linked into a game's own extension (include/baker_godot/embed.hpp). On a copy
# of sample/ whose baker.gdextension is replaced by the game's, so one library holds the
# game's C++, Baker for Godot and Baker.
#
#   tests/embed.sh path/to/godot [build-dir]
#
#  1. the game's extension builds, with this repository added as a subdirectory;
#  2. the game's C++ reads the Config the `Baker` autoload opened, and follows its layers;
#  3. the runtime's own tests pass on that extension as they do on this repository's.
set -uo pipefail
godot="$1"
here="$(cd "$(dirname "$0")/.." && pwd)"
build="${2:-$here/build-embed}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failures=0
check() {  # check CONDITION-STATUS DESCRIPTION
    if [ "$1" -eq 0 ]; then echo "ok   $2"; else echo "FAIL $2"; failures=$((failures + 1)); fi
}

cmake -S "$here/tests/embed" -B "$build" -DCMAKE_BUILD_TYPE=Debug -DGODOTCPP_TARGET=template_debug \
    ${EMBED_CMAKE_ARGS:-} > "$work/configure.log" 2>&1 \
    && cmake --build "$build" --config Debug --parallel 4 > "$work/build.log" 2>&1
status=$?
check $status "the game's extension builds with the runtime linked in"
if [ $status -ne 0 ]; then
    tail -30 "$work/configure.log" "$work/build.log" 2>/dev/null
    exit 1
fi
lib="$(find "$build/out" -maxdepth 1 \( -name 'libembed_game.so' -o -name 'libembed_game.dll' \
    -o -name 'libembed_game.dylib' \) | head -1)"

. "$here/tests/copy_sample.sh"
mkdir "$work/sample"
copy_sample "$work/sample"
# The game's project: the addon's scripts, without the addon's own extension.
rm -rf "$work/sample/addons/baker/bin" "$work/sample/addons/baker/baker.gdextension"* \
    "$work/sample/data/agent.dta"
mkdir "$work/sample/bin"
cp "$lib" "$work/sample/bin/"
name="$(basename "$lib")"
cat > "$work/sample/game.gdextension" <<END
[configuration]

entry_symbol = "embed_game_init"
compatibility_minimum = "4.7"
reloadable = false

[libraries]

linux.x86_64 = "res://bin/$name"
windows.x86_64 = "res://bin/$name"
macos = "res://bin/$name"
END
cp "$here/tests/embed/embed_test.gd" "$here/tests/embed/embed_test.tscn" "$work/sample/"
"$godot" --headless --path "$work/sample" --import >/dev/null 2>&1 || true
"$godot" --headless --path "$work/sample" --import >/dev/null 2>&1

timeout 120 "$godot" --headless --path "$work/sample" res://embed_test.tscn > "$work/embed.log" 2>&1
status=$?
grep -E '^(ok|FAIL) ' "$work/embed.log"
check $status "the game's C++ and the autoload share one Baker"
[ $status -ne 0 ] && tail -20 "$work/embed.log"

timeout 300 "$godot" --headless --path "$work/sample" res://tests/runtime_test.tscn > "$work/runtime.log" 2>&1
status=$?
check $status "the runtime's tests pass on the game's extension ($(grep -c '^ok ' "$work/runtime.log") checks)"
[ $status -ne 0 ] && grep -E '^FAIL|ERROR' "$work/runtime.log" | head -20

echo "$failures failure(s)"
exit $failures
