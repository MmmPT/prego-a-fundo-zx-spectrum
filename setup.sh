#!/bin/sh
# Descarrega e compila as ferramentas externas para ext/ (só é preciso uma vez).
set -e
cd "$(dirname "$0")"; mkdir -p ext; cd ext
[ -d ZX0 ] || git clone --depth 1 https://github.com/einar-saukas/ZX0
[ -d Z80.js ] || git clone --depth 1 https://github.com/DrGoldfire/Z80.js
[ -d sjasmplus ] || git clone --depth 1 --recursive --shallow-submodules https://github.com/z00m128/sjasmplus
[ -x ZX0/zx0 ] || cc -O2 -o ZX0/zx0 ZX0/src/zx0.c ZX0/src/optimize.c ZX0/src/compress.c ZX0/src/memory.c
[ -x sjasmplus/sjasmplus ] || make -C sjasmplus
echo "Pronto. Agora: ./build.sh"
