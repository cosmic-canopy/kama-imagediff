# @kama/imagediff roadmap

**The order of work, and nothing else.** One row per item: what it is, and a link to its reasoning in
[ROADMAP_DETAIL.md](ROADMAP_DETAIL.md) or to the decision behind it in [AGENTS.imagediff.md](AGENTS.imagediff.md#decided).
What the package is, as each piece lands, is its `SPEC.md`, and the history is the git log.

> **Keep this file short.** `tools/check-roadmap.sh` holds the split, as `@kama/image`'s and kama's guards do: a line
> ceiling, a ceiling per row, every detail section scheduled by a row, and every id valid.
>
> **`DIFF-<n>` is a permanent id, not a position.** It is assigned once, from the counter below, which the same edit
> bumps; it is never reused or renumbered, and a shipped row's id retires with it.

**Next id: DIFF-12**

**Several machines work this list,** as kama's and kyoten's (the owner, 2026-12-08: "claiming tasks before
pushing. We have been doing that on kama"). A row one of them is building starts with *Claimed: <machine>,
<date>*, pushed before the work starts; the others leave it alone, and the claim goes when the row ships or is
released.

**The order is the owner's** (2026-11-20, AGENTS.imagediff.md § Decided, 1): the interface is general from the first
commit, and each row is built when a program needs it.

## NOW: what golden-image tests need

Built: the exact comparison, and FLIP, standard (LDR), on 8-bit sRGB images ([SPEC.md](SPEC.md)). What golden-image
tests need next is built as a program needs it, from the rows below.

## LATER: as programs need them

| id | item | why |
|---|---|---|
| DIFF-3 | **HDR-FLIP**: exposures from the reference, tone mapped, the per-pixel maximum and the exposure map | [decided, 1](AGENTS.imagediff.md#decided) |
| DIFF-4 | **FLIP on more images**: 16-bit and float; Display P3 and BT.2020; PQ and HLG. An ICC-described image waits for colour management | [decided, 1](AGENTS.imagediff.md#decided) |
| DIFF-5 | **FLIP's other pooled values and its magma map**: weighted median and quartiles, minimum, maximum, the histogram | [decided, 1](AGENTS.imagediff.md#decided) |
| DIFF-6 | **A per-channel tolerance with a failing-pixel share**, as Filament's `imagediff`, Mozilla's reftest and WPT's `fuzzy` | [decided, 1](AGENTS.imagediff.md#decided) |
| DIFF-7 | **PSNR and RMSE**, as Godot's `compute_image_metrics` | [decided, 1](AGENTS.imagediff.md#decided) |
| DIFF-8 | **SSIM**, written from its paper, since dssim's code is AGPL | [decided, 1](AGENTS.imagediff.md#decided) |
| DIFF-9 | **Masks, and Filament's shift search** | [decided, 1](AGENTS.imagediff.md#decided) |
| DIFF-10 | **A command-line tool**, as Filament's `diffimg` and NVIDIA's `flip` | [decided, 1](AGENTS.imagediff.md#decided) |

## ALONGSIDE

| id | item | why |
|---|---|---|
| DIFF-11 | *Claimed: the Mac, 2026-12-10.* **The first publish**, once the tests are green on every target the package claims | [detail](ROADMAP_DETAIL.md#publish) |
