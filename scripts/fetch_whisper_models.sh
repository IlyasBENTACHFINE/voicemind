#!/usr/bin/env bash
# Downloads the official multilingual Whisper ggml models used by VoiceMind's
# on-device transcription and verifies size + SHA-256 (same values as
# WhisperModelSpec in the app). For local testing only: the app downloads
# models itself, with user consent. Models are NEVER committed (gitignored).
#
#   scripts/fetch_whisper_models.sh [tiny] [base] [small]   (default: tiny base)
#   small (465 MB) is optional and only fetched when named.
#   MODELS_DIR=/path scripts/fetch_whisper_models.sh
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
dir="${MODELS_DIR:-$root/apps/mobile/.whisper-models}"
mkdir -p "$dir"
declare -A SHA=(
  [tiny]=be07e048e1e599ad46341c8d2a135645097a538221678b7acdd1b1919c6e1b21
  [base]=60ed5bc3dd14eea856493d334349b405782ddcaf0028d4b5df4088345fba2efe
  [small]=1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b
)
declare -A SIZE=([tiny]=77691713 [base]=147951465 [small]=487601967)
models=("$@"); [ ${#models[@]} -eq 0 ] && models=(tiny base)
sha() { if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1; }
for m in "${models[@]}"; do
  [ -n "${SHA[$m]:-}" ] || { echo "unknown model: $m" >&2; exit 2; }
  f="$dir/ggml-$m.bin"
  if [ -f "$f" ] && [ "$(sha "$f")" = "${SHA[$m]}" ]; then
    echo "ggml-$m.bin: present and verified"; continue
  fi
  echo "Downloading ggml-$m.bin (${SIZE[$m]} bytes)…"
  curl -fL --retry 3 -C - -o "$f.part" \
    "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-$m.bin"
  got="$(sha "$f.part")"
  if [ "$got" != "${SHA[$m]}" ]; then
    echo "SHA-256 mismatch for ggml-$m.bin ($got)" >&2; rm -f "$f.part"; exit 1
  fi
  mv "$f.part" "$f"; echo "ggml-$m.bin: verified"
done
echo "Models in $dir"
