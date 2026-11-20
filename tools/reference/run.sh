#!/usr/bin/env bash
# tools/reference/run.sh — rebuild what the FLIP port is held to: NVIDIA's FLIP.h at d3ab02a4, compiled with this
# package's flip-reference.cpp, writes tests/fixtures/flip/ (our own test pairs as PNGs, and FLIP.h's map of each) and
# tests/src/flipexpected.kama (each pair's mean). Run by hand, never by the gate, after tools/fetch-flip.sh; commit what
# it writes. It needs a C++ compiler and libpng (msys2 UCRT64's on Windows).
#
#   tools/reference/run.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
[ -f third_party/flip/FLIP.h ] || { echo "run tools/fetch-flip.sh first" >&2; exit 1; }
mkdir -p tests/out/reference tests/fixtures/flip
# FLIP.h's arithmetic is float32 in the order it is written: no fast-math, and no contraction into fused multiply-adds.
"${CXX:-c++}" -std=c++17 -O2 -ffp-contract=off -I third_party/flip -o tests/out/reference/flip-reference \
    tools/reference/flip-reference.cpp ${LDFLAGS:-} -lpng16 -lz
tests/out/reference/flip-reference "$ROOT"
