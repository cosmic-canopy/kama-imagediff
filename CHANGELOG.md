# Changelog

All notable changes to `@kama/imagediff`. The format is [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and
this package follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] — 2026-12-10

### Added

- `compareExact`, `ExactDiff`, `ExactVerdict` and `PixelAt`: two images of any pixel format compared as each stores
  them, answering a size, a format, a colour space or an alpha mode that differs, or how many pixels differ, the first
  one in row order and both its samples, in numbers and in words.
- `formatName` and `colorSpaceName`: the names those words use.
- `compareFlip`, `FlipOptions`, `FlipMap`, `FlipErrors`, `DiffError` and `DiffErrorKind`: NVIDIA's FLIP, standard
  (LDR), ported from `FLIP.h` at `d3ab02a4`, on 8-bit sRGB images, with its error map, its mean summed in a double, and
  the count and share of pixels above an error; any other image refused with what it lacks. Held to NVIDIA's own FLIP.h:
  value for value natively on Windows x64, within 1e-5 a value on wasm, within 5e-5 natively on arm64 in debug and
  2.9e-3 in release, where clang fuses multiply-adds, and to NVIDIA's published mean on its own pair everywhere.
- `viewingPixelsPerDegree`: the viewing conditions as pixels per degree, as FLIP.h's `calculatePPD`.
- In the repository, not the package: `tools/fetch-flip.sh`, NVIDIA's FLIP fetched at a pinned commit for the
  reference program and the tests, never committed; `tools/reference/`, the reference program on NVIDIA's own FLIP.h
  that writes the tests' expected maps.

### Notes

- Needs kama 0.9.1111 or later, and `@kama/image` `^0.1.0`.
- Tested natively on Windows x64, macOS arm64 and Linux aarch64, and on wasm under node, each debug and release.
- Seeded with `kama seed` on kama 0.9.978 (2026-11-20).
