#!/usr/bin/env bash
# tools/fetch-flip.sh — fetch what this package holds its FLIP port to from NVIDIA's FLIP at a pinned commit, once per
# machine, and never commit it (AGENTS.imagediff.md § Decided, 3):
#   - third_party/flip/: FLIP.h and its LICENSE, which tools/reference/ compiles into the reference program, and
#     src/tests/test.py, which holds NVIDIA's published mean for its own pair;
#   - tests/fixtures/nvidia/: NVIDIA's test images, reference.png and test.png, which state no licence or source of their
#     own, so they are fetched here and never redistributed. The gate holds the port to NVIDIA's mean on them.
# Each file is checked against its SHA-256 below; a file that does not match is refused and removed.
#
#   tools/fetch-flip.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
COMMIT=d3ab02a4425eb167d8a4021b382a2bafc6e6c838   # NVlabs/flip main, 2026-10-13: v1.7's C++ with PR #45's mean in a double
BASE="https://raw.githubusercontent.com/NVlabs/flip/$COMMIT"

# path in the repository | where it goes | its SHA-256
FILES="
src/cpp/FLIP.h|third_party/flip/FLIP.h|c6dfe508adb7802a9f602114ece3d822dccb739ba389b97320c91cf2b1ddbc07
LICENSE|third_party/flip/LICENSE|13b955078ffb4a3215757038ab2e5fcf0cc66349d0990faec9adba8ad034e578
src/tests/test.py|third_party/flip/test.py|ad084078bc2d02a4a9e62f261c008a1edb46a9cd5b50021018452b4cc57dd9d5
images/reference.png|tests/fixtures/nvidia/reference.png|2ef97595be5d17ea33bddb272afcf67b76842d91c625611c249e455072d4d653
images/test.png|tests/fixtures/nvidia/test.png|554504b6c0183d66fb931a5f61b204ed805dfa81d3d5f28921cfcf38514243a3
"

sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }

failed=0
for row in $FILES; do
    src="${row%%|*}"; rest="${row#*|}"; dest="${rest%%|*}"; want="${rest#*|}"
    out="$ROOT/$dest"
    if [ -f "$out" ] && [ "$(sha "$out")" = "$want" ]; then echo "have  $dest"; continue; fi
    mkdir -p "$(dirname "$out")"
    curl -sSfL -o "$out.part" "$BASE/$src"
    got="$(sha "$out.part")"
    if [ "$got" != "$want" ]; then
        echo "FAIL $src: its SHA-256 is $got, not $want; removed" >&2
        rm -f "$out.part"; failed=1; continue
    fi
    mv "$out.part" "$out"
    echo "fetched $dest"
done
[ "$failed" = 0 ] || exit 1
