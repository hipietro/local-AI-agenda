#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
framework="$PWD/Vendor/llama.xcframework/macos-arm64_x86_64"
if [[ ! -d "$framework" || ! -f Models/Qwen3-0.6B-Q8_0.gguf ]]; then
    echo "Prima esegui ./scripts/prepara-ia.sh" >&2
    exit 1
fi

mkdir -p .build
swiftc -parse-as-library -O -F "$framework" -framework llama -Xlinker -rpath -Xlinker "$framework" \
    Agenda/Core/*.swift Agenda/AI/*.swift docs/prove-interprete/Verifica.swift -o .build/verifica-ia
.build/verifica-ia --ia "$@"
