# @kama/imagediff — what is true in THIS repo

The two generated files carry the general rules: `AGENTS.md` is the language, and `AGENTS.package.md` is the half a
publishable library needs. `kama agents install` writes both, and a re-install rewrites them, so they are **not**
hand-edited. This file is the project-specific third, and it is the one to edit.

## What this is

**Image comparison for kama, on `@kama/image`'s `Image`, on every target:** byte for byte, and NVIDIA's FLIP, a
perceptual error metric, ported to kama. It names no engine and needs no GPU or frame loop: it takes two images and
answers, so a renderer's tests, a game's screenshot tests, a CI service and an image tool use it alike.

The owner decided on 2026-11-20 that it is a package of its own (kyoten's `../kyoten/docs/design/rendering.md`
§ Decided, GFX-1's part 6, step 3's question 1), as Filament keeps `libs/imagediff` a library of its own on `libs/image`:
- its first users are in two packages, `@kama/graphics`' tests and its `examples/cube`, and kama lets no package read
  another's files, so the comparison cannot live in either one's harness; kyoten's hello cube is the third;
- NVIDIA's BSD-3-Clause notice then reaches only a program that compares images, never a game;
- FLIP is ported to kama, so the web leg compares too, where wgpu's `nv-flip` runs natively alone.

Its first job is golden-image tests. A frame drawn on a software GPU is held to its golden byte for byte; a frame drawn
on a player's GPU is held to the same golden by FLIP, because real GPUs cover an edge's samples a little differently.

## Where things stand

**Seeded on 2026-11-20 with `kama seed` on kama 0.9.978+g5e542c55, kyoten's pin.** DIFF-1, the exact comparison, and
DIFF-2, FLIP, standard (LDR), on 8-bit sRGB images, are built ([SPEC.md](SPEC.md)), as kyoten's GFX-1 part 6, step 3.
Its first users call it: `@kama/graphics`' tests and its `examples/cube` hold their goldens with `compareExact`, and
the cube's frame on a player's GPU with `compareFlip` (kama-graphics `5aef69c`). The other rows are built as programs need
them ([ROADMAP.md](ROADMAP.md)).

**On a fresh machine, run `tools/fetch-flip.sh` once** before the gate: it fetches NVIDIA's own test pair, which the
tests hold the port's mean to, and `FLIP.h`, which `tools/reference/run.sh` compiles into the reference program. The
reference program is run by hand, after a change to the test pairs or to the reference itself, and what it writes is
committed. kama ruled it a first-party package on 2026-11-20 (kama `b9d0e2bc`, its `docs/packages.md`), at the owner's
request.

**On 2026-12-06 the gate is green on kama 0.9.1073 and on the floor, 0.9.978,** natively on macOS arm64 and Linux
aarch64 and on wasm, each debug and release, with arm64's own tolerance (Decided, 5), and on 0.9.1073 natively on
Windows x64 and on wasm, each debug and release, with 3's: 94 cases on every leg. The manifest depends on `@kama/image`
`^0.1.0` from the registry, as a published package must. A consumer that names `@kama/image` by `path` beside it is
refused ("mix an exact pin and a version range — use the same form"): it depends on `^0.1.0` as well, and points at a
local checkout with `overrides` in a git-ignored `kama.local.json` (both measured on 0.9.1073).

**0.1.0 is published (2026-12-10)** with the floor at 0.9.1111: kyoten's pin, which each bump raises (the owner's rule
of 2026-12-08), and kama's latest release that day. The gate is green on it natively and on wasm, debug and release, on
macOS arm64 with the release's own binary and in CI on Linux x64 and Windows x64. The package leaves out `tools/`, as
every sibling's does, and `.github/` and `.kama-version`: the gate and CI belong to the repository.

## Decided

1. **Decided on 2026-11-20: the interface is general from the first commit, and the build is only what its first users
   need** (the owner, kyoten's rendering.md § Decided: "We dont' need a full featured package yet just what we need from
   it now, but the interface should be general yes").
   - **General:** it takes any `Image`, whatever its pixel format, alpha mode or colour space. Its options and results
     are types that grow without changing a call: an options value, and a `@nonExhaustive` error kind. An input not
     built for yet is refused with a typed error naming what it lacks, so adding support removes a refusal and changes
     no program.
   - **Built first:** the exact comparison, which compares what each image stores (DIFF-1); and FLIP, standard (LDR),
     on 8-bit sRGB images, with its error map, the mean summed in a double, and the share of pixels above a threshold
     (DIFF-2), the two numbers `@kama/graphics` holds a frame to.
   - **Every other metric and input is a row** ([ROADMAP.md](ROADMAP.md)), built when a program needs it.
2. **Decided on 2026-11-20: the port is from NVIDIA's FLIP at `d3ab02a4`** (`NVlabs/flip` `main`, 2026-10-13), which is
   v1.7's C++ with PR #45's mean summed in a double. FLIP has no tags. The port is `src/cpp/FLIP.h`'s CPU path, its
   arithmetic in float32 in the same order, so it can be held to NVIDIA's own code.
3. **Decided on 2026-11-20: how the port is held to NVIDIA's own answers** (the owner: "I think A sounds good to me";
   kyoten's rendering.md § Decided). FLIP's test images, `images/reference.png` and `test.png`, state no licence or
   source of their own, so they are never committed here:
   - our own small test images are made by a script in `tools/reference/` and committed;
   - NVIDIA's `FLIP.h` at `d3ab02a4`, compiled into a small reference program (`tools/reference/`), run by hand and never
     by the gate, writes each pair's error map, value by value, and its mean, committed as the expected values, as
     `@kama/image` holds its decoder to libpng's answers;
   - NVIDIA's own pair is fetched once per machine by `tools/fetch-flip.sh`, pinned by SHA-256, into a git-ignored
     folder, and the gate holds the port to NVIDIA's published mean on it;
   - the tolerance is what the port measures against the reference program, recorded, since FLIP's own
     `misc/precision.md` keeps one reference per implementation.
   - **Settled while building DIFF-2, the same day, under the owner's word above:**
     - the reference program built from FLIP.h at `d3ab02a4` gives 0.159693 on NVIDIA's pair, NVIDIA's published mean,
       so it is NVIDIA's code as NVIDIA runs it;
     - the test pairs: twelve, made from a fixed seed (edges, a ramp with noise, a single point, flat colours, colour
       blocks, noise, an image smaller than either filter, one pixel, a wide short one, grey, RGBA), each at NVIDIA's
       default viewing conditions, and three again at 30 and 120 pixels per degree, so the options reach the
       arithmetic;
     - measured: natively on Windows the port is FLIP.h value for value, debug and release; on wasm, emscripten's
       `powf` and `expf` move at most 13 values of a pair by at most 2.5e-6, and a mean by at most 3.0e-8. The
       tolerance is four times that, 1e-5 a value and 1.2e-7 a mean, and NVIDIA's pair is held to six decimals, as
       NVIDIA's own test holds its C++;
     - the tests program is not built with `reproducible-float`, so each leg uses its own C library, as a program
       calling the package does; built with it, the program gave the same map on every test run natively and on wasm;
     - an image whose colour space is unspecified is refused, never taken for sRGB, as `@kama/image` converts nothing
       silently; a program reading NVIDIA's untagged PNGs says they are sRGB, as NVIDIA's tool assumes;
     - an alpha mode of `Opaque` is taken at its word, whatever its alpha samples hold; any other mode is compared when
       every alpha is 255, the picture an opaque one is, and refused otherwise;
     - pixels per degree are above 0 and at most 10,000, about 150 times a 4K screen at arm's length, so a filter's
       radius stays within what memory holds; anything else, NaN included, is refused as `Options`;
     - the share above a threshold counts pixels strictly above it, and is a method of the map, so a caller asks for
       any threshold without a second comparison.
4. **Its licence is MIT OR Apache-2.0,** as every `@kama` package's, with NVIDIA's notice in `THIRD-PARTY-NOTICES.md`
   and in the header of each file the port holds.
5. **Decided on 2026-12-06: arm64 is held to a tolerance of its own** (the owner: "go ahead with imagediff, arm64
   tolerance and README"). The gate's first run on arm64, on kama 0.9.1073, failed natively, past 3's tolerance, which
   was measured on Windows x64 and wasm alone.
   - **Measured on macOS (Apple silicon) and on Linux aarch64, debug and release, kama 0.9.1073:**
     - release: clang's default `-ffp-contract=on` fuses a multiply and an add into one fused multiply-add, rounding
       once where FLIP.h, built with `-ffp-contract=off`, rounds twice; x86-64's baseline and wasm have no such
       instruction, and kama turns contraction off only under `reproducible-float`. Most of a pair's values move (up
       to 2,645 of the 3,072 of noise at 120 pixels per degree), by at most 7.2e-4, and a mean by at most 2.3e-5,
       both on the edge pair, and both the same on macOS and Linux;
     - debug: a debug build does not contract, since kama's overflow checks keep the multiply and the add apart (kama's
       `docs/targets.md` § `reproducible-float`). Linux's C library moves the same values emscripten's does. Apple's
       rounds `powf` and `expf` its own way more often: at most 305 values of a pair, by at most 1.24e-5, and a mean
       by at most 1.2e-8;
     - built with `reproducible-float`, both systems give wasm's map and mean on every test run, debug and release.
   - **So the tests stay built as a consumer's program is** (3), and each bound is four times what the legs it covers
     measured. On arm64: 5e-5 a value and 1.2e-7 a mean in debug, 2.9e-3 and 9.2e-5 in release. Everywhere else 3's
     bounds stand. `tests/src/flip.kama` chooses them with `@compileFor(ARCH_AARCH64, …)`. NVIDIA's pair keeps its six
     decimals on every leg.
   - A program that needs FLIP.h's own numbers on arm64 builds with `reproducible-float` (SPEC.md § FLIP).

## Where the truth is

- **This repository's documents:** `SPEC.md` is what the package is, `ROADMAP.md` the order of work, `KAMA_GAPS.md` what
  it hits in kama.
- **kyoten's decisions on it** are in `../kyoten/docs/design/rendering.md` § Decided (2026-11-20, three entries).
- **kyoten builds it, as `@kama/graphics`' need,** and drives what production grade means for it, as for its other
  packages (the owner, 2026-11-08: "The bar is production grade general solutions").

## Rules

- **Never edit `../kama` from here.** A compiler or std gap goes in [KAMA_GAPS.md](KAMA_GAPS.md), with a minimal repro
  and the kama version.
- **Name no engine.** Nothing here names kyoten or a game.
- **Verify, don't trust.** Compile the snippet, run it, read the emitted C. A doc is not evidence, including this one.
- **Test-driven** (the owner, 2026-11-08). A change starts with a test that fails without it, and a bug is fixed only
  after a test reproduces it. A case green on its first run is proved by mutation. The suite passes before every
  commit.
- **Dependencies are injected** (the owner, 2026-11-08). Code takes what it depends on as a parameter or a contract,
  so a test hands it a fake.
- **Commit on `main`, and push only when the owner asks.**

## Build

    kama check kama.json
    tools/test.sh          # the gate: natively and on wasm under node, each debug and release

**Every leg runs a debug build and a release build** (kyoten's rendering.md § Decided, 2026-11-17): a wasm release runs
Closure over its JS since kama 0.9.966 (KR-289), and a program ships that build, so the release leg's JS is held to
Closure (it names no `UTF8ToString`).

On Windows, drive kama from msys2 UCRT64 (kama's `docs/platforms/windows.md`), from `bash -lic` so `emcc` and `node`
are on the `PATH`. Where `kama` is not on the `PATH`, use kyoten's pin: `KAMA=../kyoten/.kama-pin/kama.exe tools/test.sh`.

**CI runs the gate** (`.github/workflows/ci.yml`) on GitHub's hosted runners, Linux, Windows and macOS, on `main`'s
newest commit, a newer push cancelling the run before it, and a change to docs alone, but the roadmap, running nothing.
It builds the kama `.kama-version` pins, and no other, cached by its commit. Every failure the gate meets is a FAIL
line, kama's errors and a failed build's included (`must`, `buildFailed`, kyoten's), and each is an annotation
carrying the output after it (`.github/annotate.awk`, kyoten's). A bump is a commit of its own, made with the gate green
on the new compiler, that moves the pin and raises every manifest's `"kama"` minimum to it (kyoten's web-and-native.md
§ Decided, 2026-12-08).
