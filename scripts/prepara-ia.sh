#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
mkdir -p Vendor Models
work=$(mktemp -d "Vendor/install.XXXXXX")
trap 'rm -rf "$work"' EXIT

download() {
    local url="$1" digest="$2" file="$3"
    if [[ -f "$file" ]] && echo "$digest  $file" | shasum -a 256 -c -; then
        return
    fi
    curl -fL --retry 2 --proto '=https' --proto-redir '=https' "$url" -o "$work/download"
    echo "$digest  $work/download" | shasum -a 256 -c -
    mv "$work/download" "$file"
}

download "https://github.com/ggml-org/llama.cpp/releases/download/b8500/llama-b8500-xcframework.zip" \
    aee91c41a1084de859ef3a875addbf0a99ccee532f32ec542131834becbe359c Vendor/llama-b8500.zip
download "https://huggingface.co/Qwen/Qwen3-0.6B-GGUF/resolve/23749fefcc72300e3a2ad315e1317431b06b590a/Qwen3-0.6B-Q8_0.gguf" \
    9465e63a22add5354d9bb4b99e90117043c7124007664907259bd16d043bb031 Models/Qwen3-0.6B-Q8_0.gguf

# Only extract the frameworks used by Xcode and the macOS benchmark.
unzip -q Vendor/llama-b8500.zip \
    'build-apple/llama.xcframework/ios-*/llama.framework/*' \
    'build-apple/llama.xcframework/macos-*/llama.framework/*' -d "$work"
if [[ -d Vendor/llama.xcframework ]]; then
    mv Vendor/llama.xcframework "$work/previous"
fi
mv "$work/build-apple/llama.xcframework" Vendor/
cat >Vendor/LocalAI.xcconfig <<'SETTINGS'
EXCLUDED_SOURCE_FILE_NAMES =
FRAMEWORK_SEARCH_PATHS = $(inherited) "$(SRCROOT)/Vendor/llama.xcframework/$(LLAMA_SLICE)"
SETTINGS
echo "IA locale pronta. Apri Agenda.xcodeproj e scegli Agenda Demo."
