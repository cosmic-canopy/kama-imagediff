# @kama/imagediff roadmap, the detail

Each row's reasoning: what drives it, what it builds, what it needs, what is open, and what done means. A row's
questions are asked when it comes up, measured first, and their answers are recorded in
[AGENTS.imagediff.md](AGENTS.imagediff.md) § Decided. When a row ships, its section goes: what was built is the
`SPEC.md`, and how it was decided is the git log. `tools/check-roadmap.sh` holds every section to a row.

**Every row keeps the decided design** (AGENTS.imagediff.md § Decided): any `Image` taken, an input not built for yet
refused with a typed error naming what it lacks, and options and results that grow without changing a call. Every row
is test-first: a change starts with a test that fails without it, and a case green on its first run is proved by
mutation.

<a id="exact"></a>
## DIFF-1: the exact comparison

**What drives it:** `@kama/graphics` holds a frame drawn on a software GPU to its golden byte for byte, and wrote that
comparison twice, once in its tests' `golden.kama` and once in its `examples/cube`'s `check.kama`. Both call this
instead, and their copies go.

**What it builds:** a comparison of two images of any format that never fails: same; a size that differs; a description
that differs (pixel format, alpha mode or colour space); or pixels that differ, with their count, where the first one
is, and both images' samples there. Its words are what both copies say today.

<a id="flip"></a>
## DIFF-2: FLIP, standard (LDR), on 8-bit sRGB images

**What drives it:** `@kama/graphics` holds a frame drawn on a player's GPU to its leg's software golden by two numbers,
FLIP's mean and the share of pixels above an error threshold, so one missing highlight is not averaged away (kyoten's
rendering.md § Decided, GFX-1's question 4).

**What it builds:** `src/cpp/FLIP.h`'s CPU path at `d3ab02a4`, LDR, ported in float32 in the same order: each image
taken from sRGB to linear as NVIDIA's tool takes a PNG; its error map; the mean summed in a double; and the share of
pixels above a given error, which FLIP itself reports nowhere. The viewing conditions through an options value, by
default NVIDIA's 0.7 m from a 0.7 m wide screen of 3,840 pixels, about 67 pixels per degree. Any other image is refused
with the typed error until its row is built.

**What done means:** held to NVIDIA's own code on our test images, value by value, and to NVIDIA's published mean on
its own pair (AGENTS.imagediff.md § Decided, 3), the tolerance measured and recorded.

<a id="publish"></a>
## DIFF-11: the first publish

**What it needs:**
- kama's ruling on whether `@kama/imagediff` is first-party, as kama ruled `@kama/image`. The owner relays the
  question;
- `tests/` green on every target the package claims;
- the README and the description written for the registry.
