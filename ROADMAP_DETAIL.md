# @kama/imagediff roadmap, the detail

Each row's reasoning: what drives it, what it builds, what it needs, what is open, and what done means. A row's
questions are asked when it comes up, measured first, and their answers are recorded in
[AGENTS.imagediff.md](AGENTS.imagediff.md) § Decided. When a row ships, its section goes: what was built is the
`SPEC.md`, and how it was decided is the git log. `tools/check-roadmap.sh` holds every section to a row.

**Every row keeps the decided design** (AGENTS.imagediff.md § Decided): any `Image` taken, an input not built for yet
refused with a typed error naming what it lacks, and options and results that grow without changing a call. Every row
is test-first: a change starts with a test that fails without it, and a case green on its first run is proved by
mutation.

<a id="publish"></a>
## DIFF-11: the first publish

kama ruled `@kama/imagediff` first-party on 2026-11-20 (kama `b9d0e2bc`, its `docs/packages.md`), at the owner's
request, as it ruled `@kama/image`.

**What it needs:**
- `tests/` green on every target the package claims;
- the README and the description written for the registry.

**Where it is (2026-12-06):** the README is written; the gate is green on kama 0.9.1073 and on the floor, 0.9.978,
natively on macOS arm64 and Linux aarch64 and on wasm, with arm64's own tolerance (AGENTS.imagediff.md § Decided, 5),
and on 0.9.1073 on Windows x64, natively and on wasm, with Decided 3's: 94 cases on each leg, debug and release. What
is left is the publish.
