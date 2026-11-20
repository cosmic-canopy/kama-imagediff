# @kama/imagediff — the specification

What this package **is**, written after each piece lands. Never speculative: what is described here exists and is
tested. What comes next is [ROADMAP.md](ROADMAP.md), the decided design and its reasons are
[AGENTS.imagediff.md](AGENTS.imagediff.md) § Decided, and the history is the git log and [CHANGELOG.md](CHANGELOG.md).

**Where it stands** (2026-11-20, kama 0.9.978): the exact comparison (DIFF-1), on every pixel format `@kama/image` holds,
natively on Windows (debug and release) and on wasm under node. Not published.

## Using it

Everything is `import { imagediff::… }`. It takes `@kama/image`'s `Image`, so a program imports both:

```kama fragment
import { image::Image, imagediff::compareExact, imagediff::ExactDiff, imagediff::ExactVerdict };

ExactDiff d = compareExact(reference: golden, test: frame);
if (!d.isSame()) { println(s: d.message()); }
```

`reference` is the image held to be right, a golden; `test` is the one held to it.

## The exact comparison

`fn ExactDiff compareExact(const ref Image reference, const ref Image test)` compares two images as each stores them. It
never fails: two images that cannot be compared pixel by pixel are answered as such.

**What it looks at, in order, stopping at the first that differs** (`ExactVerdict`, `@nonExhaustive`):

| verdict | when |
|---|---|
| `SizeDiffers` | the widths or the heights differ |
| `FormatDiffers` | the pixel formats differ; nothing is converted, so a 16-bit image of an 8-bit picture differs |
| `ColorSpaceDiffers` | the colour spaces describe other colours (below) |
| `AlphaDiffers` | the alpha modes differ, and either image holds an alpha below its maximum (below) |
| `PixelsDiffer` | some pixel's samples differ |
| `Same` | none of these |

- **Pixels are compared sample by sample, by their bits,** at the format's own width: 8 and 16-bit unorms, halves and
  float32s alike. A float NaN equals the same NaN, and +0 differs from -0.
- **A colour space** is its primaries and its transfer; the gamma when the transfer is `Gamma`; the chromaticities when
  the primaries are `Custom`; and the ICC profile's bytes, not its name, when a profile describes either. A gamma beside
  another transfer, which it does not describe, is not compared. The rest of an image's metadata (Exif, a rendering
  intent, cICP code points, the mastering display and the content light levels) is not part of the picture, and is not
  compared.
- **Alpha modes are compared by what they mean.** Opaque, straight and premultiplied describe the same picture wherever
  every alpha is at its maximum: 255, 65,535, a half's 1.0 or a float's 1.0. So two images whose modes differ are the
  same picture when neither holds an alpha below it, and an image whose format has no alpha channel (`R8Unorm`,
  `R16Unorm`) holds none. A grey image's second channel (`Rg8Unorm`, `Rg16Unorm`) is its alpha. Two images of the same
  mode compare their alphas as samples, as every other sample.

**What it answers** (`ExactDiff`):

| method | what |
|---|---|
| `verdict()`, `isSame()` | the verdict above |
| `differing()` | how many pixels differ, 0 unless `PixelsDiffer` |
| `first()` | `Optional<PixelAt>`: the first pixel that differs, in row order from the top left |
| `channels()` | how many samples a pixel holds |
| `referenceSample(channel:)`, `testSample(channel:)` | that pixel's samples as numbers: an unorm as its integer, a half or a float as its value; 0 for a channel the format lacks |
| `message()` | the answer in words |

`message()` says, for each verdict:
- `Same`: "the images are the same";
- `SizeDiffers`: "the reference is 4x3, the test 5x3";
- `FormatDiffers`: "the reference is Rgba16Unorm, the test Rgba8Unorm";
- `ColorSpaceDiffers`: "the reference's colour space is BT.709 primaries with the sRGB transfer, the test's BT.709
  primaries with a linear transfer";
- `AlphaDiffers`: "the reference's alpha is straight, the test's premultiplied, and an alpha below its maximum means
  another colour in each";
- `PixelsDiffer`: "1 of its 15 pixels differ, the first at (3, 1): the test's 173 210 246 31, the reference's 173 210
  247 31".

`formatName(format:)` and `colorSpaceName(space:)` give the names those words use, for a program that words its own.

## Tests

`tools/test.sh` is the gate: the roadmap's shape, `kama check` on the package and its tests, then the tests program,
one program, built debug and release, natively and for the web under node, the release leg's JS held to Closure. A leg
passes only on its count line, `imagediff tests: <n> cases, 0 failed`.

- `tests/src/exact.kama`: every verdict at every pixel format, the first pixel in row order, the samples as numbers,
  floats by their bits, the colour space's parts, alpha modes by their meaning, and the words. 43 cases.
