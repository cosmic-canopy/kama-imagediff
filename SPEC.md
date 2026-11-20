# @kama/imagediff — the specification

What this package **is**, written after each piece lands. Never speculative: what is described here exists and is
tested. What comes next is [ROADMAP.md](ROADMAP.md), the decided design and its reasons are
[AGENTS.imagediff.md](AGENTS.imagediff.md) § Decided, and the history is the git log and [CHANGELOG.md](CHANGELOG.md).

**Where it stands** (2026-11-20, kama 0.9.978): seeded. Nothing is built yet.

## Tests

`tools/test.sh` is the gate: `kama check` on the package and its tests, then the tests program, one program, built
debug and release, natively and for the web under node. A leg passes only on its count line,
`imagediff tests: <n> cases, 0 failed`.
