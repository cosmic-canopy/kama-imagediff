#!/usr/bin/env bash
# tools/test.sh — @kama/imagediff's gate: the roadmap's shape, `kama check` on the package and on its tests, then the
# tests program built debug and release and run natively, and built for the web, debug and release, and run under node,
# where its fixtures are embedded. Every leg holds the FLIP port to NVIDIA's own FLIP.h on the package's test pairs
# (tests/fixtures/flip/, from tools/reference/run.sh) and to NVIDIA's published mean on NVIDIA's own pair, which
# tools/fetch-flip.sh fetches once per machine into tests/fixtures/nvidia/.
#
#   tools/test.sh
#
# Run it from msys2 UCRT64 on Windows (bash -lic, so emcc and node are on PATH for the wasm leg), or any shell elsewhere.
# A leg with no `emcc` or `node` is skipped, and says so.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) PLAT="${MSYSTEM:-$(uname -s)}-$(uname -m)"; EXE=.exe ;;
    *) PLAT="$(uname -s)-$(uname -m)"; EXE= ;;
esac
if [ -n "${KAMA:-}" ]; then :
elif command -v kama >/dev/null 2>&1; then KAMA=kama
elif [ -x "$ROOT/../kama/out/$PLAT/kama$EXE" ]; then KAMA="$ROOT/../kama/out/$PLAT/kama$EXE"
else echo "test: no kama (set KAMA)" >&2; exit 1
fi

failed=0
step() { echo; echo "== $*"; }
# A run's last line is its count; a run that ends without one ended early, whatever its exit status.
counted() {
    local log="$1" leg="$2"
    if ! grep -q '^imagediff tests: [0-9]* cases, 0 failed$' "$log"; then
        echo "FAIL the tests ($leg): $(tail -1 "$log")"
        failed=1
    fi
}

step "the roadmap"
sh tools/check-roadmap.sh || failed=1

# NVIDIA's own pair, which the tests hold the FLIP port to NVIDIA's published mean on, is fetched, never committed
# (AGENTS.imagediff.md § Decided, 3). Without it the tests fail that case; this says why first.
step "NVIDIA's FLIP pair"
if [ -f tests/fixtures/nvidia/reference.png ] && [ -f tests/fixtures/nvidia/test.png ]; then
    echo "have tests/fixtures/nvidia/"
else
    echo "FAIL NVIDIA's FLIP pair is not fetched: run tools/fetch-flip.sh once on this machine"
    failed=1
fi

step "kama check"
"$KAMA" pkg install kama.json >/dev/null
"$KAMA" check kama.json || failed=1
"$KAMA" pkg install tests/kama.json >/dev/null
"$KAMA" check tests/kama.json || failed=1

for mode in debug release; do
    step "native, $mode"
    flag=; [ "$mode" = release ] && flag=--release
    "$KAMA" build tests/kama.json $flag -o "tests/out/native-$mode/imagedifftests$EXE" >/dev/null
    log="tests/out/native-$mode.log"
    (cd tests && "./out/native-$mode/imagedifftests$EXE") > "$log" 2>&1 || true
    grep -E '^(FAIL|imagediff tests:)' "$log" || true
    counted "$log" "native $mode"
done

# The wasm leg runs a debug build and a release build, as the native legs do (kyoten's rendering.md § Decided,
# 2026-11-17): a wasm release runs Closure over its JS since kama 0.9.966 (KR-289), and a program ships that build.
for mode in debug release; do
    step "wasm, $mode, under node"
    if command -v emcc >/dev/null 2>&1 && command -v node >/dev/null 2>&1; then
        flag=; [ "$mode" = release ] && flag=--release
        "$KAMA" build tests/kama.json $flag --target WASM -o "tests/out/wasm-$mode/imagedifftests.js" >/dev/null
        log="tests/out/wasm-$mode.log"
        (cd tests && node "out/wasm-$mode/imagedifftests.js") > "$log" 2>&1 || true
        grep -E '^(FAIL|imagediff tests:)' "$log" || true
        counted "$log" "wasm $mode"
        # A release build's JS that still names emscripten's `UTF8ToString` was never run through Closure, so the leg
        # would test nothing of what a program ships (a root manifest's `"release": { "closure": false }` does that).
        if [ "$mode" = release ] && grep -q 'UTF8ToString' "tests/out/wasm-$mode/imagedifftests.js"; then
            echo "FAIL the wasm leg, release: its JS still names UTF8ToString, so Closure never ran over it"
            failed=1
        fi
    else
        echo "skip the wasm leg, $mode: no emcc or node on PATH"
    fi
done

echo
if [ "$failed" = 0 ]; then echo "test: all passed"; else echo "test: FAILED"; exit 1; fi
