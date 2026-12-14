#!/usr/bin/env bash
# Builds the whisper_ggml plugin's native library (whisper.cpp v1.9.5, CPU)
# for the development machine so `flutter test test/native` can run the REAL
# engine on the host. Uses the exact sources the app ships (from the pub
# cache), so the tests exercise the same whisper.cpp build as Android.
#
#   scripts/build_whisper_host.sh            → apps/mobile/.whisper-host/
# Then:
#   scripts/fetch_whisper_models.sh
#   cd apps/mobile && LD_LIBRARY_PATH=$PWD/.whisper-host \
#     VOICEMIND_WHISPER_MODELS=$PWD/.whisper-models flutter test test/native
# Verified on Linux x86_64 (Ubuntu 24.04, GCC 13). macOS: see TESTING.md.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
app="$root/apps/mobile"
out="$app/.whisper-host"
(cd "$app" && flutter pub get >/dev/null)
# Resolve the plugin's location from the package config written by pub.
plugin="$(python3 - "$app/.dart_tool/package_config.json" <<'PY'
import json, sys, urllib.parse, os
cfg = json.load(open(sys.argv[1]))
for p in cfg["packages"]:
    if p["name"] == "whisper_ggml":
        uri = p["rootUri"]
        path = urllib.parse.urlparse(uri).path if uri.startswith("file:") else os.path.join(os.path.dirname(sys.argv[1]), uri)
        print(os.path.normpath(urllib.parse.unquote(path)))
PY
)"
[ -d "$plugin/linux" ] || { echo "whisper_ggml sources not found at $plugin" >&2; exit 1; }
mkdir -p "$out/build"
cmake -S "$plugin/linux" -B "$out/build" -DCMAKE_BUILD_TYPE=Release ${CMAKE_GENERATOR:+-G "$CMAKE_GENERATOR"}
cmake --build "$out/build" --parallel
cp "$out"/build/libwhisper_ggml.* "$out/"
echo "Built: $(ls "$out"/libwhisper_ggml.*)"
