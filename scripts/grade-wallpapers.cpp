// Physically-Based Metallic Wallpaper Grader for the Liquid-Chrome Suite
// Transforms monochrome silver/chrome wallpapers (desktop w.jpg & lock m.jpg) into
// matching metallic finishes (chrome, dark_chrome, bordeaux, gold, cyber_pink, iridescent, aubergine, dark_sapphire)
// using the exact transfer curves of Hypr-chrome-border + Sobel surface-curvature normals.
//
// Build:
//   g++ -O3 -std=c++17 -fopenmp grade-wallpapers.cpp $(pkg-config --cflags --libs cairo) -o grade-wallpapers
//
// Usage:
//   ./grade-wallpapers --in <src.png> --out <dst.png> --style <style>

#include <cairo/cairo.h>

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <filesystem>
#include <iostream>
#include <string>
#include <vector>

namespace fs = std::filesystem;

struct Vec3 {
    double x = 0, y = 0, z = 0;
    Vec3 operator+(const Vec3& o) const { return {x + o.x, y + o.y, z + o.z}; }
    Vec3 operator*(double s) const { return {x * s, y * s, z * s}; }
};

static inline double clampd(double x, double a, double b) { return std::max(a, std::min(b, x)); }
static inline double mixd(double a, double b, double t) { return a + (b - a) * t; }
static inline Vec3   mix3(const Vec3& a, const Vec3& b, double t) {
    return {mixd(a.x, b.x, t), mixd(a.y, b.y, t), mixd(a.z, b.z, t)};
}
static inline double smoothstep(double e0, double e1, double x) {
    double t = clampd((x - e0) / (e1 - e0), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

enum class FinishStyle { Chrome, DarkChrome, Bordeaux, Gold, CyberPink, Iridescent, Aubergine, DarkSapphire };

static FinishStyle parseStyle(const std::string& s) {
    if (s == "dark_chrome" || s == "dark-chrome") return FinishStyle::DarkChrome;
    if (s == "bordeaux" || s == "bordeaux_velvet") return FinishStyle::Bordeaux;
    if (s == "gold") return FinishStyle::Gold;
    if (s == "cyber_pink" || s == "cyber-pink") return FinishStyle::CyberPink;
    if (s == "iridescent") return FinishStyle::Iridescent;
    if (s == "aubergine" || s == "aubergine_velvet" || s == "berenjena" || s == "purple" || s == "morado") return FinishStyle::Aubergine;
    if (s == "dark_sapphire" || s == "dark-sapphire" || s == "sapphire" || s == "zafiro" || s == "blue" || s == "azul") return FinishStyle::DarkSapphire;
    return FinishStyle::Chrome;
}

int main(int argc, char** argv) {
    std::string inPath, outPath, styleStr = "chrome";
    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        if (a == "--in" && i + 1 < argc) inPath = argv[++i];
        else if (a == "--out" && i + 1 < argc) outPath = argv[++i];
        else if (a == "--style" && i + 1 < argc) styleStr = argv[++i];
    }
    if (inPath.empty() || outPath.empty()) {
        std::cerr << "Usage: " << argv[0] << " --in <src.png> --out <dst.png> --style <style>\n";
        return 1;
    }

    FinishStyle style = parseStyle(styleStr);

    cairo_surface_t* src = cairo_image_surface_create_from_png(inPath.c_str());
    if (cairo_surface_status(src) != CAIRO_STATUS_SUCCESS) {
        std::cerr << "Failed to load PNG: " << inPath << "\n";
        return 1;
    }

    const int W    = cairo_image_surface_get_width(src);
    const int H    = cairo_image_surface_get_height(src);
    const int strd = cairo_image_surface_get_stride(src);
    const uint8_t* sData = cairo_image_surface_get_data(src);

    // Precompute luminance buffer for Sobel curvature normals (essential for iridescent & cyber_pink rim)
    std::vector<float> lumBuf(size_t(W) * size_t(H), 0.0f);
#pragma omp parallel for schedule(static)
    for (int y = 0; y < H; ++y) {
        const uint32_t* row = reinterpret_cast<const uint32_t*>(sData + y * strd);
        for (int x = 0; x < W; ++x) {
            uint32_t p = row[x];
            double   r = ((p >> 16) & 0xFF) / 255.0;
            double   g = ((p >> 8) & 0xFF) / 255.0;
            double   b = (p & 0xFF) / 255.0;
            lumBuf[size_t(y) * W + x] = float(0.2126 * r + 0.7152 * g + 0.0722 * b);
        }
    }

    cairo_surface_t* dst  = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, W, H);
    uint8_t*         dDat = cairo_image_surface_get_data(dst);
    const int        dStr = cairo_image_surface_get_stride(dst);

    auto sampleLum = [&](int x, int y) -> double {
        x = std::max(0, std::min(W - 1, x));
        y = std::max(0, std::min(H - 1, y));
        return double(lumBuf[size_t(y) * W + x]);
    };

#pragma omp parallel for schedule(static)
    for (int y = 0; y < H; ++y) {
        uint32_t* dRow = reinterpret_cast<uint32_t*>(dDat + y * dStr);
        for (int x = 0; x < W; ++x) {
            double lum = sampleLum(x, y);

            // Preserve pure pitch-black obsidian background cleanly (no muddy color tinting in shadows!)
            double metalMask = smoothstep(0.015, 0.095, lum);
            if (metalMask <= 1e-4) {
                dRow[x] = 0xFF000000;
                continue;
            }

            // Local Sobel gradient for pseudo-3D metallic curvature angle
            double gx = (sampleLum(x + 1, y - 1) + 2.0 * sampleLum(x + 1, y) + sampleLum(x + 1, y + 1))
                      - (sampleLum(x - 1, y - 1) + 2.0 * sampleLum(x - 1, y) + sampleLum(x - 1, y + 1));
            double gy = (sampleLum(x - 1, y + 1) + 2.0 * sampleLum(x, y + 1) + sampleLum(x + 1, y + 1))
                      - (sampleLum(x - 1, y - 1) + 2.0 * sampleLum(x, y - 1) + sampleLum(x + 1, y - 1));

            Vec3 col = {lum, lum, lum};

            if (style == FinishStyle::Chrome) {
                // Crisp liquid silver with subtle cool chrome polish
                double peak = smoothstep(0.65, 0.98, lum);
                col = {lum * 0.98, lum * 0.99, lum * 1.04};
                col = mix3(col, {1.0, 1.0, 1.0}, peak * 0.45);
            } else if (style == FinishStyle::DarkChrome) {
                // Smoked obsidian dark-chrome: deep slate-steel body with razor-sharp icy specular gleam
                double darkBody = std::pow(lum, 1.55) * 0.56;
                double spec     = std::pow(smoothstep(0.52, 0.98, lum), 1.8);
                col = {darkBody * 0.88, darkBody * 0.93, darkBody * 1.12};
                col = col + Vec3{0.68, 0.75, 0.90} * spec * 0.72;
            } else if (style == FinishStyle::Bordeaux) {
                // Bordeaux Velvet (#642025): deep wine-burgundy metal with velvety crimson sheen & rose-silver peaks
                double l   = std::pow(lum, 0.95);
                Vec3   bas = {l * 0.72, l * 0.14, l * 0.19};
                double mid = smoothstep(0.24, 0.72, lum);
                double pk  = smoothstep(0.70, 0.98, lum);
                col = mix3(bas, {0.68, 0.17, 0.22}, mid * 0.48);
                col = mix3(col, {0.98, 0.64, 0.68}, pk * 0.78);
            } else if (style == FinishStyle::Gold) {
                // 24k Molten Liquid Gold: deep antique bronze shadows, rich gold midtones, champagne-white peaks
                double l   = std::pow(lum, 0.96);
                Vec3   bas = {l * 1.12, l * 0.74, l * 0.13};
                double mid = smoothstep(0.25, 0.72, lum);
                double pk  = smoothstep(0.72, 0.99, lum);
                col = mix3(bas, {0.98, 0.76, 0.22}, mid * 0.45);
                col = mix3(col, {1.00, 0.94, 0.74}, pk * 0.82);
            } else if (style == FinishStyle::CyberPink) {
                // Cyber Pink liquid chrome: deep plum shadows, vivid neon magenta body, electric cyan counter-rim!
                double l    = std::pow(lum, 0.95);
                Vec3   bas  = {l * 1.14, l * 0.18, l * 0.74};
                double pk   = smoothstep(0.68, 0.98, lum);
                double cyan = smoothstep(0.05, 0.35, gx + gy * 0.6) * smoothstep(0.18, 0.75, lum);
                col = mix3(bas, {1.00, 0.72, 0.92}, pk * 0.72);
                col = mix3(col, {0.18, 0.88, 1.00}, cyan * 0.42);
            } else if (style == FinishStyle::Iridescent) {
                // Holographic Oil-Slick Liquid Mercury driven by surface curvature + spatial wave + luminance!
                double nx    = double(x) / double(W);
                double ny    = double(y) / double(H);
                double phase = lum * 5.2 + nx * 3.8 + ny * 2.6 + gx * 2.4 - gy * 2.0;
                Vec3   iri   = {
                    0.52 + 0.48 * std::cos(phase),
                    0.52 + 0.48 * std::cos(phase + 2.094),
                    0.52 + 0.48 * std::cos(phase + 4.188),
                };
                Vec3   oil = {lum * (0.28 + 1.25 * iri.x), lum * (0.28 + 1.25 * iri.y), lum * (0.28 + 1.25 * iri.z)};
                double pk  = smoothstep(0.76, 0.99, lum);
                col        = mix3(oil, {0.96, 0.97, 1.00}, pk * 0.62);
            } else if (style == FinishStyle::Aubergine) {
                // Aubergine Velvet (#311432): deep dark eggplant-plum metal with velvety plum sheen & muted lilac peaks
                double l   = std::pow(lum, 1.05);
                Vec3   bas = {l * 0.50, l * 0.18, l * 0.52};
                double mid = smoothstep(0.24, 0.74, lum);
                double pk  = smoothstep(0.72, 0.98, lum);
                col = mix3(bas, {0.48, 0.18, 0.50}, mid * 0.46);
                col = mix3(col, {0.84, 0.62, 0.86}, pk * 0.72);
            } else if (style == FinishStyle::DarkSapphire) {
                // Dark Sapphire (#082567): deep abyssal navy-sapphire metal with royal cobalt sheen & steel-azure peaks
                double l   = std::pow(lum, 1.02);
                Vec3   bas = {l * 0.07, l * 0.27, l * 0.74};
                double mid = smoothstep(0.24, 0.74, lum);
                double pk  = smoothstep(0.72, 0.98, lum);
                col = mix3(bas, {0.09, 0.30, 0.74}, mid * 0.48);
                col = mix3(col, {0.56, 0.74, 0.98}, pk * 0.74);
            }

            col = col * metalMask;

            auto toU8 = [](double v) -> uint32_t {
                return static_cast<uint32_t>(std::round(clampd(v, 0.0, 1.0) * 255.0));
            };
            dRow[x] = (0xFFu << 24) | (toU8(col.x) << 16) | (toU8(col.y) << 8) | toU8(col.z);
        }
    }

    fs::create_directories(fs::path(outPath).parent_path());
    cairo_surface_mark_dirty(dst);
    cairo_surface_write_to_png(dst, outPath.c_str());
    cairo_surface_destroy(dst);
    cairo_surface_destroy(src);
    std::cout << "graded " << outPath << " (" << W << "x" << H << ", " << styleStr << ")\n";
    return 0;
}
