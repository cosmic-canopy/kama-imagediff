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

**Seeded on 2026-11-20 with `kama seed` on kama 0.9.978+g5e542c55, kyoten's pin.** DIFF-1, the exact comparison, is
built ([SPEC.md](SPEC.md)). DIFF-2, FLIP on 8-bit sRGB images, is next ([ROADMAP.md](ROADMAP.md)), as kyoten's GFX-1
part 6, step 3. Whether it is a first-party package is kama's to rule; the owner relays the request kyoten drafted
(`../kyoten/.scratch/s41/imagediff-ruling-request.md`, machine-local).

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
4. **Its licence is MIT OR Apache-2.0,** as every `@kama` package's, with NVIDIA's notice in `THIRD-PARTY-NOTICES.md`
   and in the header of each file the port holds.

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
