// tools/reference/flip-reference.cpp — what @kama/imagediff's FLIP port is held to: NVIDIA's own FLIP.h at d3ab02a4
// (third_party/flip/FLIP.h, fetched by tools/fetch-flip.sh), run on this package's own test images.
//
// It makes each test pair here, from a fixed seed, so the images are ours (AGENTS.imagediff.md § Decided, 3); writes
// each image as an 8-bit sRGB PNG into tests/fixtures/flip/; takes each to linear RGB as NVIDIA's tool takes a PNG
// (each sample / 255, then FLIP's own sRGB decode, FLIPToolHelpers.h L550-553); runs FLIP.h's evaluate, LDR, at its
// default pixels per degree; and writes each error map, float32 by float32 in row order, little-endian, into
// tests/fixtures/flip/<name>.map, and the table of pairs with each map's mean, summed in a double in row order, into
// tests/src/flipexpected.kama. Given NVIDIA's own pair in tests/fixtures/nvidia/, it prints FLIP.h's mean on it too, to
// be held to NVIDIA's published 0.159693 (src/tests/test.py).
//
// Run by hand, never by the gate: tools/reference/run.sh.
#include "FLIP.h"
#include <png.h>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

namespace {

struct Pair {
    std::string name;
    int width, height, channels;   // channels: 1 (grey), 3 (RGB) or 4 (RGBA, every alpha 255)
    std::vector<uint8_t> reference, test;
};

uint32_t state = 0x9E3779B9u;
uint32_t next() { state ^= state << 13; state ^= state >> 17; state ^= state << 5; return state; }
uint8_t byte() { return uint8_t(next() >> 24); }
uint8_t clampByte(int v) { return uint8_t(v < 0 ? 0 : v > 255 ? 255 : v); }

bool writePng(const std::string& path, const Pair& p, const std::vector<uint8_t>& samples) {
    FILE* f = std::fopen(path.c_str(), "wb");
    if (!f) return false;
    png_structp png = png_create_write_struct(PNG_LIBPNG_VER_STRING, nullptr, nullptr, nullptr);
    png_infop info = png_create_info_struct(png);
    if (setjmp(png_jmpbuf(png))) { png_destroy_write_struct(&png, &info); std::fclose(f); return false; }
    png_init_io(png, f);
    int type = p.channels == 1 ? PNG_COLOR_TYPE_GRAY : p.channels == 3 ? PNG_COLOR_TYPE_RGB : PNG_COLOR_TYPE_RGBA;
    png_set_IHDR(png, info, p.width, p.height, 8, type, PNG_INTERLACE_NONE, PNG_COMPRESSION_TYPE_DEFAULT,
                 PNG_FILTER_TYPE_DEFAULT);
    png_set_sRGB(png, info, PNG_sRGB_INTENT_PERCEPTUAL);
    png_write_info(png, info);
    for (int y = 0; y < p.height; y++) {
        png_write_row(png, const_cast<png_bytep>(samples.data() + size_t(y) * p.width * p.channels));
    }
    png_write_end(png, nullptr);
    png_destroy_write_struct(&png, &info);
    std::fclose(f);
    return true;
}

// An 8-bit RGB PNG, as NVIDIA's tool reads its pair (stb_image, three channels).
bool readRgbPng(const std::string& path, int& width, int& height, std::vector<uint8_t>& rgb) {
    png_image image;
    std::memset(&image, 0, sizeof image);
    image.version = PNG_IMAGE_VERSION;
    if (!png_image_begin_read_from_file(&image, path.c_str())) return false;
    image.format = PNG_FORMAT_RGB;
    rgb.resize(PNG_IMAGE_SIZE(image));
    if (!png_image_finish_read(&image, nullptr, rgb.data(), 0, nullptr)) return false;
    width = int(image.width);
    height = int(image.height);
    return true;
}

// Each pixel as three linear floats: a sample / 255, then FLIP's sRGB decode; grey is the same on all three, and an
// alpha (every one 255 here) is dropped, as NVIDIA's tool drops it.
std::vector<float> linear(const std::vector<uint8_t>& samples, int pixels, int channels) {
    std::vector<float> out(size_t(pixels) * 3);
    for (int i = 0; i < pixels; i++) {
        for (int c = 0; c < 3; c++) {
            uint8_t v = samples[size_t(i) * channels + (channels == 1 ? 0 : c)];
            out[size_t(i) * 3 + c] = FLIP::color3::sRGBToLinearRGB(float(v) / 255.0f);
        }
    }
    return out;
}

std::vector<float> flip(const std::vector<float>& ref, const std::vector<float>& test, int width, int height, float ppd) {
    FLIP::Parameters parameters;
    parameters.PPD = ppd;
    float meanFloat = 0.0f;
    float* map = nullptr;
    FLIP::evaluate(ref.data(), test.data(), width, height, false, parameters, false, true, meanFloat, &map);
    std::vector<float> out(map, map + size_t(width) * height);
    delete[] map;
    return out;
}

double meanOf(const std::vector<float>& map, int width, int height) {
    double sum = 0.0;
    for (int y = 0; y < height; y++) for (int x = 0; x < width; x++) sum += map[size_t(y) * width + x];
    return sum / (double(width) * double(height));
}

Pair make(const char* name, int width, int height, int channels) {
    Pair p{name, width, height, channels, {}, {}};
    p.reference.assign(size_t(width) * height * channels, 0);
    p.test.assign(size_t(width) * height * channels, 0);
    return p;
}

void set(std::vector<uint8_t>& s, const Pair& p, int x, int y, int r, int g, int b) {
    size_t at = (size_t(y) * p.width + x) * p.channels;
    if (p.channels == 1) { s[at] = clampByte(r); return; }
    s[at] = clampByte(r); s[at + 1] = clampByte(g); s[at + 2] = clampByte(b);
    if (p.channels == 4) s[at + 3] = 255;
}

std::vector<Pair> pairs() {
    state = 0x9E3779B9u;   // the same images on every call
    std::vector<Pair> all;
    {   // a vertical edge, black to white, and the test's one pixel to the right
        Pair p = make("edge", 48, 32, 3);
        for (int y = 0; y < p.height; y++) for (int x = 0; x < p.width; x++) {
            int r = x < 24 ? 0 : 255, t = x < 25 ? 0 : 255;
            set(p.reference, p, x, y, r, r, r); set(p.test, p, x, y, t, t, t);
        }
        all.push_back(p);
    }
    {   // a grey ramp, and the test's with noise of up to three steps
        Pair p = make("gradient", 64, 16, 3);
        for (int y = 0; y < p.height; y++) for (int x = 0; x < p.width; x++) {
            int v = x * 4;
            int n = int(next() % 7) - 3;
            set(p.reference, p, x, y, v, v, v); set(p.test, p, x, y, v + n, v + n, v + n);
        }
        all.push_back(p);
    }
    {   // a flat grey, and the test's one white pixel at its centre
        Pair p = make("point", 33, 33, 3);
        for (int y = 0; y < p.height; y++) for (int x = 0; x < p.width; x++) {
            set(p.reference, p, x, y, 128, 128, 128);
            bool centre = x == 16 && y == 16;
            set(p.test, p, x, y, centre ? 255 : 128, centre ? 255 : 128, centre ? 255 : 128);
        }
        all.push_back(p);
    }
    {   // one flat colour against another close to it
        Pair p = make("flat", 20, 12, 3);
        for (int y = 0; y < p.height; y++) for (int x = 0; x < p.width; x++) {
            set(p.reference, p, x, y, 200, 80, 40); set(p.test, p, x, y, 190, 90, 40);
        }
        all.push_back(p);
    }
    {   // blocks of colour, half of the test's with their channels turned
        Pair p = make("colours", 40, 30, 3);
        for (int by = 0; by < 5; by++) for (int bx = 0; bx < 5; bx++) {
            int r = byte(), g = byte(), b = byte();
            bool turned = (bx + by) % 2 == 0;
            for (int y = by * 6; y < by * 6 + 6; y++) for (int x = bx * 8; x < bx * 8 + 8; x++) {
                set(p.reference, p, x, y, r, g, b);
                if (turned) set(p.test, p, x, y, g, b, r); else set(p.test, p, x, y, r, g, b);
            }
        }
        all.push_back(p);
    }
    {   // smaller than either filter's radius
        Pair p = make("tiny", 3, 2, 3);
        for (size_t i = 0; i < p.reference.size(); i++) { p.reference[i] = byte(); p.test[i] = byte(); }
        all.push_back(p);
    }
    {   // the same image: a map of zeros
        Pair p = make("same", 16, 16, 3);
        for (size_t i = 0; i < p.reference.size(); i++) { p.reference[i] = byte(); }
        p.test = p.reference;
        all.push_back(p);
    }
    {   // noise against noise
        Pair p = make("noise", 64, 48, 3);
        for (size_t i = 0; i < p.reference.size(); i++) { p.reference[i] = byte(); p.test[i] = byte(); }
        all.push_back(p);
    }
    {   // wide and short, shorter than the filters' radius: stripes, the test's one pixel along
        Pair p = make("wide", 200, 6, 3);
        for (int y = 0; y < p.height; y++) for (int x = 0; x < p.width; x++) {
            int r = (x / 5) % 2 ? 230 : 30, t = ((x + 1) / 5) % 2 ? 230 : 30;
            set(p.reference, p, x, y, r, 60, 255 - r); set(p.test, p, x, y, t, 60, 255 - t);
        }
        all.push_back(p);
    }
    {   // grey, one channel: noise of up to eight steps
        Pair p = make("grey", 24, 24, 1);
        for (size_t i = 0; i < p.reference.size(); i++) {
            int v = byte();
            p.reference[i] = uint8_t(v);
            p.test[i] = clampByte(v + int(next() % 17) - 8);
        }
        all.push_back(p);
    }
    {   // RGBA with every alpha 255
        Pair p = make("alpha", 24, 18, 4);
        for (int y = 0; y < p.height; y++) for (int x = 0; x < p.width; x++) {
            int r = byte(), g = byte(), b = byte();
            set(p.reference, p, x, y, r, g, b);
            set(p.test, p, x, y, x % 3 == 0 ? 255 - r : r, g, b);
        }
        all.push_back(p);
    }
    {   // one pixel
        Pair p = make("one", 1, 1, 3);
        set(p.reference, p, 0, 0, 10, 20, 30); set(p.test, p, 0, 0, 200, 100, 50);
        all.push_back(p);
    }
    return all;
}

std::string hex32(float v) {
    uint32_t bits;
    std::memcpy(&bits, &v, 4);
    char text[32];
    std::snprintf(text, sizeof text, "0x%08Xui32", bits);
    return text;
}

std::string hex64(double v) {
    uint64_t bits;
    std::memcpy(&bits, &v, 8);
    char text[32];
    std::snprintf(text, sizeof text, "0x%016llXui64", (unsigned long long)bits);
    return text;
}

}  // namespace

int main(int argc, char** argv) {
    std::string root = argc > 1 ? argv[1] : ".";
    std::string fixtures = root + "/tests/fixtures/flip/";
    std::string kama =
        "// The FLIP pairs and what NVIDIA's FLIP.h at d3ab02a4 says of each: generated by tools/reference/run.sh, do not edit.\n"
        "// Each pair's images are tests/fixtures/flip/<name>.reference.png and .test.png, its map <name>.map.\n\n"
        "import { FlipTable };\nexport { fillFlipExpected };\n\nfn void fillFlipExpected(ref FlipTable t) {\n";
    const float defaultPpd = FLIP::Parameters().PPD;
    // every pair at NVIDIA's default viewing conditions, and three again at others, so the options reach the arithmetic
    struct Run { std::string pair; float ppd; std::string name; };
    std::vector<Run> runs;
    for (const Pair& p : pairs()) runs.push_back({p.name, defaultPpd, p.name});
    runs.push_back({"edge", 30.0f, "edge-30ppd"});
    runs.push_back({"point", 30.0f, "point-30ppd"});
    runs.push_back({"noise", 120.0f, "noise-120ppd"});
    std::vector<Pair> all = pairs();
    for (const Pair& p : all) {
        if (!writePng(fixtures + p.name + ".reference.png", p, p.reference) ||
            !writePng(fixtures + p.name + ".test.png", p, p.test)) {
            std::fprintf(stderr, "could not write %s's images\n", p.name.c_str());
            return 1;
        }
    }
    for (const Run& run : runs) {
        const Pair* found = nullptr;
        for (const Pair& q : all) if (q.name == run.pair) found = &q;
        const Pair& p = *found;
        int pixels = p.width * p.height;
        std::vector<float> map = flip(linear(p.reference, pixels, p.channels), linear(p.test, pixels, p.channels),
                                      p.width, p.height, run.ppd);
        FILE* f = std::fopen((fixtures + run.name + ".map").c_str(), "wb");
        if (!f) { std::fprintf(stderr, "could not write %s.map\n", run.name.c_str()); return 1; }
        for (float v : map) {
            uint32_t bits;
            std::memcpy(&bits, &v, 4);
            uint8_t le[4] = {uint8_t(bits), uint8_t(bits >> 8), uint8_t(bits >> 16), uint8_t(bits >> 24)};
            std::fwrite(le, 1, 4, f);
        }
        std::fclose(f);
        double mean = meanOf(map, p.width, p.height);
        std::printf("%-13s %3dx%-3d %d channel(s), %.4f ppd: mean %.9f\n", run.name.c_str(), p.width, p.height,
                    p.channels, run.ppd, mean);
        kama += "    t.add(name: \"" + run.name + "\", pair: \"" + p.name + "\", width: " + std::to_string(p.width) +
                ", height: " + std::to_string(p.height) + ", channels: " + std::to_string(p.channels) +
                ", ppd: bitcast<float32>(" + hex32(run.ppd) + "), mean: bitcast<float64>(" + hex64(mean) + "));\n";
    }
    kama += "}\n";
    FILE* k = std::fopen((root + "/tests/src/flipexpected.kama").c_str(), "wb");
    if (!k) { std::fprintf(stderr, "could not write tests/src/flipexpected.kama\n"); return 1; }
    std::fwrite(kama.data(), 1, kama.size(), k);
    std::fclose(k);

    int w = 0, h = 0, w2 = 0, h2 = 0;
    std::vector<uint8_t> ref, test;
    if (readRgbPng(root + "/tests/fixtures/nvidia/reference.png", w, h, ref) &&
        readRgbPng(root + "/tests/fixtures/nvidia/test.png", w2, h2, test) && w == w2 && h == h2) {
        std::vector<float> map = flip(linear(ref, w * h, 3), linear(test, w * h, 3), w, h, FLIP::Parameters().PPD);
        double mean = meanOf(map, w, h);
        std::printf("nvidia    %dx%d: mean %.6f (%.9f), NVIDIA publishes 0.159693\n", w, h, mean, mean);
        FILE* f = std::fopen((root + "/tests/out/nvidia.map").c_str(), "wb");
        if (f) { std::fwrite(map.data(), 4, map.size(), f); std::fclose(f); }
    } else {
        std::printf("nvidia    not fetched: tools/fetch-flip.sh\n");
    }
    return 0;
}
