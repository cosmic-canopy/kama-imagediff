# Changelog

All notable changes to `@kama/imagediff`. The format is [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and
this package follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `compareExact`, `ExactDiff`, `ExactVerdict` and `PixelAt`: two images of any pixel format compared as each stores
  them, answering a size, a format, a colour space or an alpha mode that differs, or how many pixels differ, the first
  one in row order and both its samples, in numbers and in words.
- `formatName` and `colorSpaceName`: the names those words use.

### Notes

- Seeded with `kama seed` on kama 0.9.978 (2026-11-20).
