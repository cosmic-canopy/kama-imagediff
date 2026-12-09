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
# A leg with no `emcc` or `node` is skipped, and says so. Every failure is a FAIL line.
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
# Every failure the gate meets is a FAIL line, which CI annotates as it is printed (.github/annotate.awk): kama's own
# errors and a build's log print none. `must` runs a command the gate holds to pass and names it when it does not;
# `quiet` drops a command's output but not must's FAIL line; `buildFailed` shows a failed build's last lines, then
# names it. From kyoten's tools/test.sh.
must() {
    local what="$1"; shift
    "$@" && return 0
    echo "FAIL $what: exit $?"
    failed=1
}
quiet() { "$@" > /dev/null; }
buildFailed() {
    local what="$1" log="$2"
    tail -n 20 "$log"
    echo "FAIL $what did not build: its log is $log"
    failed=1
}
gateCase() {
    local name="$1" want="$2" got="$3"
    if [ "$got" = "$want" ]; then echo "ok   gate: $name"
    else echo "FAIL gate: $name: said '$got', where '$want'"; failed=1; fi
}
# A run's last line is its count; a run that ends without one ended early, whatever its exit status.
counted() {
    local log="$1" leg="$2"
    if ! grep -q '^imagediff tests: [0-9]* cases, 0 failed$' "$log"; then
        echo "FAIL the tests ($leg): $(tail -1 "$log")"
        failed=1
    fi
}

step "the gate's own verdicts, crafted"
mkdir -p tests/out
gateCase "a command that passes says nothing" "failed=0" "$(failed=0; must "a pass" true; echo "failed=$failed")"
gateCase "a command that fails is named with its exit status, and the gate goes on" \
    "FAIL a refusal: exit 3"$'\n'"failed=1" "$(failed=0; must "a refusal" sh -c 'exit 3'; echo "failed=$failed")"
gateCase "a quiet command's output is dropped, and its failure still named" \
    "FAIL a quiet refusal: exit 4"$'\n'"failed=1" \
    "$(failed=0; must "a quiet refusal" quiet sh -c 'echo said; exit 4'; echo "failed=$failed")"
printf 'line %s\n' 1 2 3 > tests/out/crafted-build.log
gateCase "a failed build shows its log's end, then is named, and the gate goes on" \
    $'line 1\nline 2\nline 3\n'"FAIL the crafted program did not build: its log is tests/out/crafted-build.log"$'\n'"failed=1" \
    "$(failed=0; buildFailed "the crafted program" tests/out/crafted-build.log; echo "failed=$failed")"

step "the roadmap"
must "tools/check-roadmap.sh" sh tools/check-roadmap.sh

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
for manifest in kama.json tests/kama.json; do
    must "kama pkg install $manifest" quiet "$KAMA" pkg install "$manifest"
    must "kama check $manifest" "$KAMA" check "$manifest"
done

for mode in debug release; do
    step "native, $mode"
    flag=; [ "$mode" = release ] && flag=--release
    mkdir -p "tests/out/native-$mode"
    rm -f "tests/out/native-$mode/imagedifftests$EXE"
    if ! "$KAMA" build tests/kama.json $flag -o "tests/out/native-$mode/imagedifftests$EXE" > "tests/out/build-native-$mode.log" 2>&1; then
        buildFailed "the tests program, native, $mode," "tests/out/build-native-$mode.log"
        continue
    fi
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
        mkdir -p "tests/out/wasm-$mode"
        rm -f "tests/out/wasm-$mode/imagedifftests.js"
        if ! "$KAMA" build tests/kama.json $flag --target WASM -o "tests/out/wasm-$mode/imagedifftests.js" \
                > "tests/out/build-wasm-$mode.log" 2>&1; then
            buildFailed "the tests program for the web, $mode," "tests/out/build-wasm-$mode.log"
            continue
        fi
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
