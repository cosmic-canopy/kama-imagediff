# @kama/imagediff

Image comparison for [kama](https://kama-lang.org), on every target kama builds for, the web included: **byte for byte,
and NVIDIA's FLIP**, a perceptual error metric, ported to kama. Its first job is golden-image tests. It takes
`@kama/image`'s `Image`, names no engine and needs no GPU, so a renderer's tests, a screenshot test, a CI service and an
image tool use it alike.

```sh
kama pkg add kama.json @kama/image --version ^0.1.0         # from the official registry, registry.kama-lang.org
kama pkg add kama.json @kama/imagediff --version ^0.1.0
```

A program depends on both: an image comes from `@kama/image`, a PNG decoded or a frame read back, and this package
compares two of them. Needs **kama ≥ 0.9.1111**, declared as `"kama": ">=0.9.1111"` in the manifest, so an older
compiler is refused by name rather than failing inside the source.

```kama
import { core::println, image::Image,
         imagediff::compareExact, imagediff::ExactDiff, imagediff::compareFlip, imagediff::FlipOptions,
         imagediff::FlipMap, imagediff::DiffError };

// A frame held to its golden: byte for byte when a software GPU drew it, and by FLIP when a real one did, since real
// GPUs cover an edge's samples a little differently.
fn bool matchesGolden(const ref Image golden, const ref Image frame, bool byFlip) {
    ExactDiff d = compareExact(reference: golden, test: frame);
    if (d.isSame()) { return true; }
    if (!byFlip) { println(s: d.message()); return false; }    // "1 of its 15 pixels differ, the first at (3, 1): …"
    Result<FlipMap, DiffError> r = compareFlip(reference: golden, test: frame, options: FlipOptions.defaults());
    return match (r) {
        case Ok(value: m): m.mean() < 0.01 && m.shareAbove(error: 0.5f32) < 0.001;   // the thresholds are the test's
        case Err(error: e): { println(s: e.message()); := false; }  // "FLIP is built for sRGB images so far …"
    };
}
```

## What it compares

**`compareExact`** compares two images as each stores them, at every pixel format `@kama/image` holds, and never fails.
It answers the first of these that differs: the size; the pixel format, since nothing is converted; the colour space;
the alpha mode, where an alpha below its maximum makes the two mean other colours; the samples, compared by their bits,
floats included. When pixels differ it says how many, which is first in row order, and both its samples, in numbers and
in words.

**`compareFlip`** is NVIDIA's FLIP, standard (LDR): an error for every pixel, from 0 (the same) to 1, weighing a
difference by how visible it is to a viewer at a given distance. Its `FlipMap` holds the map, its mean, and how many
pixels are above an error and what share of the image they are: what a mean averages away, such as one missing
highlight. `FlipOptions.defaults()` are NVIDIA's viewing conditions, and `viewingPixelsPerDegree` gives others.

FLIP compares two opaque 8-bit sRGB images of one size so far. Anything else is refused with a `DiffError` naming what
it lacks, never guessed at: a PNG that names no colour space is refused until the program says what it is
(`image.setColorSpace(space: ColorSpace.srgb())`). HDR-FLIP, 16-bit and float images, wider gamuts and more metrics
follow, in the order [ROADMAP.md](ROADMAP.md) gives.

## How close it is to NVIDIA's FLIP

The port is `FLIP.h`'s CPU path at NVIDIA's `d3ab02a4`, in float32 and in FLIP.h's order, held to NVIDIA's own code
compiled beside it, on 15 test runs:

| built | how far a value and a mean are from FLIP.h's |
|---|---|
| Windows x64, debug and release | none: the same values, and the same mean to the last bit |
| wasm, debug and release | at most 2.5e-6 and 3.0e-8: emscripten's `powf` and `expf` round their own way in the last bit |
| arm64 (macOS, Linux), debug | at most 1.24e-5 and 3.0e-8: each system's `powf` and `expf`, as on wasm |
| arm64 (macOS, Linux), release | at most 7.2e-4 and 2.3e-5: clang fuses a multiply and an add into one instruction, rounding once where FLIP.h rounds twice |

On every one, NVIDIA's own pair gives 0.159693, NVIDIA's published mean. A program built with kama's
`reproducible-float` gives the same map on every target: measured, the same values and the same mean on Windows, macOS,
Linux and wasm. [SPEC.md](SPEC.md) is the whole contract: every verdict, every refusal and its words, and every
measurement.

## Nothing is vendored

The package is written in kama, on `@kama/image`: no C library, and nothing to install on any target. NVIDIA's
BSD 3-Clause notice comes with the FLIP port ([THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)), so it reaches a program
that compares images and no other.

## Tests

`tests/` is one program, run natively and on the web under node, each in debug and release: 94 cases on each. The exact
comparison is held to every verdict at every pixel format. The FLIP port is held to FLIP.h value by value, within the
measured bounds above, on twelve test pairs of this package's own, three of them again at other viewing conditions. The
expected maps are written by NVIDIA's code, never by hand. NVIDIA's own pair states no licence, so `tools/fetch-flip.sh`
fetches it, pinned by SHA-256, and it is never committed. `tools/test.sh`, in the repository, runs all of it.

## License

Licensed under either of [MIT](LICENSE-MIT) or [Apache-2.0](LICENSE-APACHE), at your option. The FLIP port carries
NVIDIA's BSD 3-Clause notice ([THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)).
