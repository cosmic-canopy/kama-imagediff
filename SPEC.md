# @kama/imagediff — the specification

What this package **is**, written after each piece lands. Never speculative: what is described here exists and is
tested. What comes next is [ROADMAP.md](ROADMAP.md), the decided design and its reasons are
[AGENTS.imagediff.md](AGENTS.imagediff.md) § Decided, and the history is the git log and [CHANGELOG.md](CHANGELOG.md).

**Where it stands** (2026-12-10, kama 0.9.1111): the exact comparison (DIFF-1), on every pixel format `@kama/image`
holds, and FLIP, standard (LDR), on 8-bit sRGB images (DIFF-2), held to NVIDIA's own FLIP.h; natively and on wasm under
node, debug and release: on Windows x64, macOS arm64 and Linux x64 with kama 0.9.1111, and on Linux aarch64 with
0.9.1073. Published as 0.1.0 (2026-12-10).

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

## FLIP

`fn Result<FlipMap, DiffError> compareFlip(const ref Image reference, const ref Image test, const ref FlipOptions options)`
is NVIDIA's FLIP, standard (LDR): a perceptual error for every pixel of `test` against `reference`, from 0 (the same) to
1, which weighs a difference by how visible it is to a viewer at the given distance. It is a port of `src/cpp/FLIP.h`'s
CPU path at NVIDIA's `d3ab02a4`, carrying NVIDIA's notice ([THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)).

```kama fragment
import { imagediff::compareFlip, imagediff::FlipOptions, imagediff::FlipMap, imagediff::DiffError };

Result<FlipMap, DiffError> r = compareFlip(reference: golden, test: frame, options: FlipOptions.defaults());
match (r) {
    case Ok(value: m): { float64 mean = m.mean(); float64 visible = m.shareAbove(error: 0.5f32); }
    case Err(error: e): { println(s: e.message()); }
};
```

**What it is built for, so far:** two images of one size, of at least one pixel, each 8-bit (`R8Unorm`, `Rg8Unorm` or
`Rgba8Unorm`), in sRGB (`Bt709` primaries with the `Srgb` transfer), and opaque: an alpha mode of `Opaque`, or every
alpha 255. Grey is the same on all three channels, and an alpha of 255 is dropped, as NVIDIA's tool reads a PNG. Each
sample is taken to linear by FLIP's own sRGB decode (each sample / 255 first), as NVIDIA's tool takes a PNG. Anything
else is refused with a `DiffError` naming what it lacks (`DiffErrorKind`, `@nonExhaustive`):

| kind | when | its words, for example |
|---|---|---|
| `Size` | the sizes differ, or an image has no pixel | "FLIP compares two images of one size, of at least one pixel: the reference is 6x4, the test 7x4" |
| `Format` | an image is not 8-bit | "FLIP is built for 8-bit images so far (R8Unorm, Rg8Unorm, Rgba8Unorm): the reference is Rgba16Unorm" |
| `ColorSpace` | an image is not sRGB, an unspecified colour space included: nothing is taken for sRGB unsaid | "FLIP is built for sRGB images so far (BT.709 primaries with the sRGB transfer): the test's colour space is BT.709 primaries with a linear transfer" |
| `Alpha` | an image that is not `Opaque` holds an alpha below 255 | "FLIP compares opaque pixels so far: the test holds an alpha below 255" |
| `Options` | pixels per degree not above 0 and at most 10,000, or not a number | "FLIP's pixels per degree are above 0 and at most 10000: they are 0" |

`Format`, `ColorSpace` and `Alpha` name inputs the roadmap builds for (HDR-FLIP, more depths and colour spaces), and
building one removes its refusal. A program whose PNG names no colour space, as NVIDIA's test images do, says what it is
(`image.setColorSpace(space: ColorSpace.srgb())`) before comparing.

**`FlipOptions`**, a value: `pixelsPerDegree`, the viewing conditions. `FlipOptions.defaults()` is NVIDIA's: 0.7 m from
a screen 0.7 m wide showing 3,840 pixels across, about 67.02 pixels per degree.
`viewingPixelsPerDegree(distance:, screenWidth:, screenPixels:)` gives it for other conditions, as FLIP.h's
`calculatePPD`.

**`FlipMap`**, the answer:

| method | what |
|---|---|
| `width()`, `height()` | the images' size |
| `errors()` | every pixel's error, row by row from the top left, a `ConstView<float32>` (`borrow m.errors() as e { … }`) |
| `errorAt(x:, y:)` | one pixel's error; 0 outside the image |
| `mean()` | the mean error, summed in a double row by row, as FLIP.h at `d3ab02a4` sums it |
| `countAbove(error:)`, `shareAbove(error:)` | how many pixels' error is strictly above `error`, and that as a share of every pixel, 0 to 1: what a mean averages away, such as one missing highlight. FLIP itself reports no such number |

**How exactly it is FLIP.h's.** The arithmetic is float32, in FLIP.h's order, with each constant FLIP.h folds in float32
divided at run time from the same operands. Held to NVIDIA's own FLIP.h, compiled into this package's reference program
(`tools/reference/`) on its 15 test runs (12 pairs, three at other viewing conditions):
- natively on Windows, debug and release, the port's map is FLIP.h's value for value, and its mean the same double: both
  are built on the same C library;
- on wasm, debug and release, emscripten's C library rounds `powf` and `expf` its own way in the last bit, so a few
  values move: at most 13 of a pair's, by at most 2.5e-6, and a mean by at most 3.0e-8 (the six-pixel pair, one of
  whose values moved). The tests' tolerance is four times that: 1e-5 a value, 1.2e-7 a mean;
- natively on arm64, debug, Linux's C library moves the same values emscripten's does, and Apple's rounds more of them
  its own way: at most 305 of a pair's, by at most 1.24e-5, and a mean by at most 1.2e-8. The tests' tolerance there is
  four times the most either moved: 5e-5 a value, 1.2e-7 a mean;
- natively on arm64, release, clang fuses a multiply and an add into one fused multiply-add, rounding once where FLIP.h
  rounds twice; x86-64's baseline and wasm have no such instruction. Most of a pair's values move, by at most 7.2e-4,
  and a mean by at most 2.3e-5 (the edge pair), on macOS and Linux alike. The tests' tolerance there is four times
  that: 2.9e-3 a value, 9.2e-5 a mean;
- on NVIDIA's own pair, 1920 x 1080, the mean is 0.159693 to six decimals, NVIDIA's published number, on every leg.
  Natively the release build's mean there differs from the debug build's by 2.6e-13 (0.15969267858303 against
  0.15969267858276), within the tolerance.

A program built with kama's `reproducible-float` takes `powf` and `expf` from musl on every target and fuses no
multiply-add, so its maps agree across targets, value for value, and differ from a platform C library's in the last
bit as wasm's do: measured, the tests program built with it gave the same map and mean on every test run natively on
Windows, natively on macOS and Linux arm64, debug and release, and on wasm.

## Tests

`tools/test.sh` is the gate: the roadmap's shape, `kama check` on the package and its tests, then the tests program,
one program, built debug and release, natively and for the web under node, the release leg's JS held to Closure. A leg
passes only on its count line, `imagediff tests: <n> cases, 0 failed`.

- `tests/src/exact.kama`: every verdict at every pixel format, the first pixel in row order, the samples as numbers,
  floats by their bits, the colour space's parts, alpha modes by their meaning, and the words. 43 cases.
- `tests/src/flip.kama`: the port held to FLIP.h's map value by value and to its mean on every test run in
  `tests/fixtures/flip/` (`tests/src/flipexpected.kama`, both written by `tools/reference/run.sh`), within the tolerance
  above; NVIDIA's own pair held to NVIDIA's published mean; every refusal and its words; grey, grey with alpha and RGBA
  giving one map; the share above a threshold; the viewing conditions. 51 cases.
- **The test pairs are this package's own,** made by the reference program from a fixed seed: edges, a ramp with noise,
  a single point, flat colours, colour blocks, noise, images smaller than either filter and one pixel, grey, and RGBA.
  NVIDIA's own pair states no licence of its own, so it is never committed: `tools/fetch-flip.sh` fetches it once per
  machine, pinned by SHA-256, into `tests/fixtures/nvidia/`, and the gate fails until it has.
