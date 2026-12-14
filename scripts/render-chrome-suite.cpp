// Unified 3D SDF Molten Liquid-Chrome Suite Renderer
// Renders Quickshell, Rofi, and Hyprlock assets using the EXACT Hypr-chrome-border
// molten liquid-mercury SDF + Studio HDRI + secondary self-reflection engine.
//
// Build:
//   g++ -O3 -std=c++17 -fopenmp render-chrome-suite.cpp $(pkg-config --cflags --libs cairo) -o render-chrome-suite
//
// Usage:
//   ./render-chrome-suite --target quickshell --out <dir> --style <style> [--scale 2] [--ssaa 2]
//   ./render-chrome-suite --target rofi       --out <dir> --style <style> [--backdrop <cathedral-raw.png>]
//   ./render-chrome-suite --target hyprlock   --out <dir> --style <style>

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
    Vec3 operator-(const Vec3& o) const { return {x - o.x, y - o.y, z - o.z}; }
    Vec3 operator*(double s) const { return {x * s, y * s, z * s}; }
    Vec3 operator/(double s) const { return {x / s, y / s, z / s}; }
    Vec3 operator-() const { return {-x, -y, -z}; }
};

static inline double dot(const Vec3& a, const Vec3& b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline double length(const Vec3& v) { return std::sqrt(dot(v, v)); }
static inline Vec3   normalize(const Vec3& v) {
    double l = length(v);
    return l > 1e-12 ? (v / l) : Vec3{0, 0, 1};
}
static inline double clampd(double x, double a, double b) { return std::max(a, std::min(b, x)); }
static inline double mixd(double a, double b, double t) { return a + (b - a) * t; }
static inline Vec3   mix3(const Vec3& a, const Vec3& b, double t) {
    return {mixd(a.x, b.x, t), mixd(a.y, b.y, t), mixd(a.z, b.z, t)};
}
static inline double smoothstep(double e0, double e1, double x) {
    double t = clampd((x - e0) / (e1 - e0), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}
static inline double smin(double a, double b, double k) {
    if (k <= 1e-6)
        return std::min(a, b);
    double h = clampd(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mixd(b, a, h) - k * h * (1.0 - h);
}
static inline Vec3   reflect3(const Vec3& I, const Vec3& N) { return I - N * (2.0 * dot(N, I)); }
static inline double tonemap(double x) {
    x = std::max(0.0, x);
    return clampd((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

enum class FinishStyle { Chrome, DarkChrome, CyberPink, Iridescent, Gold, Bordeaux, Aubergine, DarkSapphire };

static FinishStyle parseStyle(const std::string& s) {
    if (s == "dark_chrome" || s == "dark-chrome")
        return FinishStyle::DarkChrome;
    if (s == "cyber_pink" || s == "cyber-pink")
        return FinishStyle::CyberPink;
    if (s == "iridescent")
        return FinishStyle::Iridescent;
    if (s == "gold")
        return FinishStyle::Gold;
    if (s == "bordeaux" || s == "bordeaux_velvet")
        return FinishStyle::Bordeaux;
    if (s == "aubergine" || s == "aubergine_velvet" || s == "berenjena" || s == "purple" || s == "morado")
        return FinishStyle::Aubergine;
    if (s == "dark_sapphire" || s == "dark-sapphire" || s == "sapphire" || s == "zafiro" || s == "blue" || s == "azul")
        return FinishStyle::DarkSapphire;
    return FinishStyle::Chrome;
}

static Vec3 styleAccentEdge(FinishStyle st) {
    switch (st) {
        case FinishStyle::Bordeaux:     return {0.42, 0.075, 0.105};
        case FinishStyle::Gold:         return {0.38, 0.25, 0.055};
        case FinishStyle::CyberPink:    return {0.42, 0.055, 0.29};
        case FinishStyle::Iridescent:   return {0.20, 0.08, 0.38};
        case FinishStyle::Aubergine:    return {0.28, 0.095, 0.30};
        case FinishStyle::DarkSapphire: return {0.04, 0.145, 0.40};
        case FinishStyle::DarkChrome:   return {0.30, 0.040, 0.058};
        default:                        return {0.35, 0.044, 0.065};
    }
}

static Vec3 styleGemBright(FinishStyle st) {
    switch (st) {
        case FinishStyle::Bordeaux:     return {0.92, 0.16, 0.24};
        case FinishStyle::Gold:         return {1.00, 0.78, 0.20};
        case FinishStyle::CyberPink:    return {1.00, 0.18, 0.68};
        case FinishStyle::Iridescent:   return {0.42, 0.85, 1.00};
        case FinishStyle::Aubergine:    return {0.66, 0.24, 0.68};
        case FinishStyle::DarkSapphire: return {0.14, 0.42, 0.92};
        default:                        return {0.96, 0.12, 0.18};
    }
}

// ============================================================================
// Exact Hypr-chrome-border Studio HDRI Dome
// ============================================================================
static Vec3 sampleStudioEnv(const Vec3& R, FinishStyle style) {
    Vec3   dir       = normalize(R);
    double u         = std::atan2(dir.y, dir.x);
    double v         = clampd(dir.z, -1.0, 1.0);
    double warpedV   = v + 0.14 * std::sin(u * 2.0 + 0.4);
    double horizBand = std::exp(-std::pow((warpedV - 0.06) * 5.8, 2.0));
    double upperBand = std::exp(-std::pow((warpedV - 0.48) * 9.0, 2.0));
    double upperSky  = smoothstep(0.04, 0.86, v);
    double lowerBnc  = smoothstep(-0.04, -0.78, v);

    Vec3 col = {0.09, 0.11, 0.15};
    col      = mix3(col, Vec3{0.86, 0.90, 0.98}, upperSky * 0.85);
    col      = mix3(col, Vec3{0.36, 0.40, 0.50}, lowerBnc * 0.65);
    col      = mix3(col, Vec3{0.015, 0.02, 0.032}, horizBand * 0.94);
    col      = mix3(col, Vec3{0.05, 0.06, 0.09}, upperBand * 0.55);

    double sb1   = smoothstep(0.55, 0.92, dot(dir, normalize({-0.55, -0.60, 0.58})));
    double sb2   = smoothstep(0.65, 0.95, dot(dir, normalize({0.72, -0.42, 0.54})));
    double sb3   = smoothstep(0.72, 0.96, dot(dir, normalize({0.45, 0.78, 0.42})));
    double ring  = std::exp(-std::pow((v - 0.34) * 14.0, 2.0)) * (0.55 + 0.45 * std::cos(u * 2.0 + 0.7));
    double ring2 = std::exp(-std::pow((v + 0.26) * 12.0, 2.0)) * (0.5 + 0.5 * std::sin(u * 3.0 - 0.4));

    col = col + Vec3{1.45, 1.50, 1.60} * sb1;
    col = col + Vec3{0.95, 1.05, 1.25} * sb2;
    col = col + Vec3{0.75, 0.82, 0.95} * sb3;
    col = col + Vec3{0.88, 0.92, 1.00} * ring * 0.75;
    col = col + Vec3{0.42, 0.48, 0.60} * ring2 * 0.45;

    if (style == FinishStyle::DarkChrome) {
        col = col * 0.22;
        col = {col.x * 0.90, col.y * 0.94, col.z * 1.08};
        col = col + Vec3{0.85, 0.92, 1.08} * (std::pow(sb1, 2.2) * 0.80 + std::pow(sb2, 2.5) * 0.45);
        col = col + Vec3{0.32, 0.36, 0.46} * (ring * 0.35);
    } else if (style == FinishStyle::CyberPink) {
        double lum      = 0.2126 * col.x + 0.7152 * col.y + 0.0722 * col.z;
        Vec3   pinkBase = {lum * 1.38 + 0.08, lum * 0.26, lum * 0.88 + 0.05};
        double hotSpec  = smoothstep(0.65, 1.45, lum);
        col             = mix3(pinkBase, Vec3{1.35, 0.82, 1.15}, hotSpec * 0.65);
        col             = col + Vec3{1.50, 0.15, 0.85} * (sb1 * 0.35 + ring * 0.35);
        col             = col + Vec3{0.15, 0.95, 1.35} * (sb3 * 0.55 + ring2 * 0.45);
    } else if (style == FinishStyle::Iridescent) {
        double lum   = 0.2126 * col.x + 0.7152 * col.y + 0.0722 * col.z;
        double phase = dir.x * 4.2 + dir.y * 3.6 + dir.z * 5.8;
        Vec3   iri   = {
            0.52 + 0.48 * std::cos(phase),
            0.52 + 0.48 * std::cos(phase + 2.094),
            0.52 + 0.48 * std::cos(phase + 4.188),
        };
        Vec3   oilCol = {lum * (0.25 + 1.45 * iri.x), lum * (0.25 + 1.45 * iri.y), lum * (0.25 + 1.45 * iri.z)};
        double peak   = smoothstep(0.85, 1.55, lum);
        col           = mix3(oilCol, Vec3{1.15, 1.18, 1.25}, peak * 0.45);
    } else if (style == FinishStyle::Gold) {
        double lum      = 0.2126 * col.x + 0.7152 * col.y + 0.0722 * col.z;
        Vec3   goldBase = {lum * 1.45 + 0.04, lum * 0.96, lum * 0.16};
        double peak     = smoothstep(0.75, 1.50, lum);
        col             = mix3(goldBase, Vec3{1.45, 1.28, 0.78}, peak * 0.65);
    } else if (style == FinishStyle::Bordeaux) {
        double lum          = 0.2126 * col.x + 0.7152 * col.y + 0.0722 * col.z;
        Vec3   bordeauxBase = {lum * 0.42 + 0.025, lum * 0.11 + 0.005, lum * 0.14 + 0.008};
        double midSheen     = smoothstep(0.32, 1.05, lum);
        double peak         = smoothstep(1.12, 1.85, lum);
        col                 = mix3(bordeauxBase, Vec3{0.56, 0.15, 0.19}, midSheen * 0.42);
        col                 = mix3(col, Vec3{0.96, 0.48, 0.52}, peak * 0.45);
        col                 = col + Vec3{0.34, 0.08, 0.11} * (sb1 * 0.22 + ring * 0.20);
        col                 = col + Vec3{0.26, 0.09, 0.13} * (sb2 * 0.20);
    } else if (style == FinishStyle::Aubergine) {
        double lum           = 0.2126 * col.x + 0.7152 * col.y + 0.0722 * col.z;
        Vec3   aubergineBase = {lum * 0.32 + 0.022, lum * 0.11 + 0.007, lum * 0.34 + 0.024};
        double midSheen      = smoothstep(0.32, 1.08, lum);
        double peak          = smoothstep(1.10, 1.85, lum);
        col                  = mix3(aubergineBase, Vec3{0.44, 0.16, 0.46}, midSheen * 0.42);
        col                  = mix3(col, Vec3{0.82, 0.54, 0.86}, peak * 0.46);
        col                  = col + Vec3{0.28, 0.09, 0.30} * (sb1 * 0.24 + ring * 0.22);
        col                  = col + Vec3{0.22, 0.08, 0.26} * (sb2 * 0.20);
    } else if (style == FinishStyle::DarkSapphire) {
        double lum          = 0.2126 * col.x + 0.7152 * col.y + 0.0722 * col.z;
        Vec3   sapphireBase = {lum * 0.055 + 0.004, lum * 0.19 + 0.014, lum * 0.52 + 0.038};
        double midSheen     = smoothstep(0.32, 1.08, lum);
        double peak         = smoothstep(1.10, 1.85, lum);
        col                 = mix3(sapphireBase, Vec3{0.08, 0.27, 0.68}, midSheen * 0.44);
        col                 = mix3(col, Vec3{0.48, 0.68, 0.98}, peak * 0.48);
        col                 = col + Vec3{0.06, 0.22, 0.56} * (sb1 * 0.24 + ring * 0.22);
        col                 = col + Vec3{0.08, 0.24, 0.48} * (sb2 * 0.20);
    }
    return col;
}

// ============================================================================
// 3D Primitives: Curved Thorn + Molten Knuckle Blob
// ============================================================================
struct Thorn {
    Vec3   p0, p1, p2;
    double r0 = 2.0, r1 = 0.16;
    double zSquash = 1.15;
    double crest   = 0.46;
    double blendK  = 2.6;
    double minX = 0, maxX = 0, minY = 0, maxY = 0;

    void finalize() {
        double pad = std::max(r0, r1) + blendK + 3.0;
        minX = std::min({p0.x, p1.x, p2.x}) - pad;
        maxX = std::max({p0.x, p1.x, p2.x}) + pad;
        minY = std::min({p0.y, p1.y, p2.y}) - pad;
        maxY = std::max({p0.y, p1.y, p2.y}) + pad;
    }
};

static double sdThorn(const Vec3& p, const Thorn& th) {
    if (p.x < th.minX || p.x > th.maxX || p.y < th.minY || p.y > th.maxY)
        return 1e5;
    constexpr int SEGS = 10;
    double        best = 1e5;
    auto          evalB = [&](double t) -> Vec3 {
        double u = 1.0 - t;
        return th.p0 * (u * u) + th.p1 * (2.0 * u * t) + th.p2 * (t * t);
    };
    Vec3 a = th.p0;
    for (int i = 1; i <= SEGS; ++i) {
        double t0 = double(i - 1) / SEGS;
        double t1 = double(i) / SEGS;
        Vec3   b  = evalB(t1);
        Vec3   pa = p - a, ba = b - a;
        double h       = clampd(dot(pa, ba) / std::max(1e-9, dot(ba, ba)), 0.0, 1.0);
        Vec3   d       = pa - ba * h;
        double tGlobal = mixd(t0, t1, h);
        double rad     = mixd(th.r1, th.r0, std::pow(1.0 - tGlobal, 0.78));
        double dxy     = std::sqrt(d.x * d.x + d.y * d.y);
        double dz      = std::abs(d.z) * th.zSquash;
        double rd      = std::sqrt(dxy * dxy + dz * dz);
        double cr      = std::pow(std::pow(dxy + 1e-6, 1.55) + std::pow(dz + 1e-6, 1.55), 1.0 / 1.55);
        double dst     = mixd(rd, cr, th.crest) - rad;
        if (dst < best)
            best = dst;
        a = b;
    }
    return best;
}

struct Blob {
    Vec3   c, r;
    double blendK = 2.6;
    double minX = 0, maxX = 0, minY = 0, maxY = 0;

    void finalize() {
        double pad = std::max(r.x, r.y) + blendK + 3.0;
        minX = c.x - pad;
        maxX = c.x + pad;
        minY = c.y - pad;
        maxY = c.y + pad;
    }
};

static double sdBlob(const Vec3& p, const Blob& b) {
    if (p.x < b.minX || p.x > b.maxX || p.y < b.minY || p.y > b.maxY)
        return 1e5;
    Vec3   q  = {(p.x - b.c.x) / b.r.x, (p.y - b.c.y) / b.r.y, (p.z - b.c.z) / b.r.z};
    double k0 = length(q);
    if (k0 < 1e-9)
        return -std::min({b.r.x, b.r.y, b.r.z});
    double k1 = length(Vec3{q.x / b.r.x, q.y / b.r.y, q.z / b.r.z});
    return k0 * (k0 - 1.0) / k1;
}

struct Gem {
    double x = 0, y = 0, r = 3.0;
};

struct PieceSpec {
    int                w = 200, h = 100;
    std::vector<Thorn> thorns;
    std::vector<Blob>  blobs;
    std::vector<Gem>   gems;
    bool               hasGlass    = true;
    double             accentGlow  = 0.35;
    double             glassAlpha  = 0.92;
    double             glassFillBoost = 0.0; // >0 fills entire interior with accent glow (selected banner/hover)

    void addThornQ(Vec3 p0, Vec3 p1, Vec3 p2, double r0, double r1,
                   double blendK = 2.6, bool mirrorX = true, bool mirrorY = true) {
        double W = double(w), H = double(h);
        auto   push = [&](double sx, double sy) {
            auto mapP = [&](const Vec3& q) -> Vec3 {
                return {sx > 0 ? q.x : (W - q.x), sy > 0 ? q.y : (H - q.y), q.z};
            };
            Thorn t;
            t.p0 = mapP(p0); t.p1 = mapP(p1); t.p2 = mapP(p2);
            t.r0 = r0; t.r1 = r1; t.blendK = blendK;
            t.finalize();
            thorns.push_back(t);
        };
        push(1, 1);
        if (mirrorX) push(-1, 1);
        if (mirrorY) push(1, -1);
        if (mirrorX && mirrorY) push(-1, -1);
    }

    void addBlobQ(Vec3 c, Vec3 r, double blendK = 2.6, bool mirrorX = true, bool mirrorY = true) {
        double W = double(w), H = double(h);
        auto   push = [&](double sx, double sy) {
            Blob b;
            b.c = {sx > 0 ? c.x : (W - c.x), sy > 0 ? c.y : (H - c.y), c.z};
            b.r = r; b.blendK = blendK;
            b.finalize();
            blobs.push_back(b);
        };
        push(1, 1);
        if (mirrorX) push(-1, 1);
        if (mirrorY) push(1, -1);
        if (mirrorX && mirrorY) push(-1, -1);
    }
};

// ============================================================================
// Scene 1: 9-Slice Rectangular Molten Chrome Frame (Quickshell Cards/Panels & Rofi Window)
// ============================================================================
struct RectFrameScene {
    PieceSpec spec;
    double    W, H, insetX, insetY, cornerR, railRXY, railRZ, railZ;
    bool      ornateMidEdges;

    RectFrameScene(int w, int h, double inX, double inY, double cR, double rXY, double rZ,
                   double accentGlow, double glassAlpha, bool ornateMid, bool addTopCrest) {
        spec.w          = w;
        spec.h          = h;
        W               = double(w);
        H               = double(h);
        insetX          = inX;
        insetY          = inY;
        cornerR         = cR;
        railRXY         = rXY;
        railRZ          = rZ;
        railZ           = rZ + 1.2;
        ornateMidEdges  = ornateMid;
        spec.accentGlow = accentGlow;
        spec.glassAlpha = glassAlpha;

        const double Z  = railZ;
        const double x0 = insetX;
        const double y0 = insetY;
        const double s  = railRXY / 2.6; // scale factor relative to ~2.6px rail

        // Molten corner knuckle + dramatic Hypr-chrome-border corner cluster (4-way mirrored)
        spec.addBlobQ({x0 + 2.5 * s, y0 + 2.5 * s, Z + 0.9 * s}, {5.2 * s, 5.2 * s, 3.8 * s}, 3.4 * s, true, true);
        // Diagonal outer horn
        spec.addThornQ({x0 + 2.0 * s, y0 + 2.0 * s, Z + 1.0 * s},
                       {x0 - 5.2 * s, y0 - 4.2 * s, Z + 1.7 * s},
                       {std::max(1.5, x0 - 11.5 * s), std::max(1.5, y0 - 11.5 * s), Z + 0.2},
                       3.3 * s, 0.18, 3.3 * s, true, true);
        // Hero curved inward crescent talon
        spec.addThornQ({x0 + 3.0 * s, y0 + 3.0 * s, Z + 0.9 * s},
                       {x0 + 13.5 * s, y0 + 6.5 * s, Z + 1.6 * s},
                       {x0 + 22.0 * s, y0 + 17.5 * s, Z + 0.2},
                       3.0 * s, 0.18, 3.2 * s, true, true);
        // Swept dorsal outer horns (top & left)
        spec.addThornQ({x0 + 8.0 * s, y0 - 0.5 * s, Z + 0.7 * s},
                       {x0 + 17.0 * s, y0 - 6.2 * s, Z + 1.3 * s},
                       {x0 + 28.0 * s, std::max(1.5, y0 - 10.5 * s), Z + 0.2},
                       2.4 * s, 0.17, 2.8 * s, true, true);
        spec.addThornQ({x0 - 0.5 * s, y0 + 8.0 * s, Z + 0.7 * s},
                       {x0 - 6.2 * s, y0 + 17.0 * s, Z + 1.3 * s},
                       {std::max(1.5, x0 - 10.5 * s), y0 + 28.0 * s, Z + 0.2},
                       2.4 * s, 0.17, 2.8 * s, true, true);
        // Secondary inward claws hugging top & left edges
        spec.addThornQ({x0 + 12.0 * s, y0 + 1.0 * s, Z + 0.6 * s},
                       {x0 + 19.5 * s, y0 + 5.5 * s, Z + 1.1 * s},
                       {x0 + 26.5 * s, y0 + 11.0 * s, Z + 0.2},
                       2.0 * s, 0.16, 2.4 * s, true, true);
        spec.addThornQ({x0 + 1.0 * s, y0 + 12.0 * s, Z + 0.6 * s},
                       {x0 + 5.5 * s, y0 + 19.5 * s, Z + 1.1 * s},
                       {x0 + 11.0 * s, y0 + 26.5 * s, Z + 0.2},
                       2.0 * s, 0.16, 2.4 * s, true, true);

        if (ornateMidEdges) {
            // Swept barbs along top/bottom rails (for fixed-size windows like Rofi 520x690)
            double cx = W * 0.5;
            for (double frac : {0.26, 0.40}) {
                double rx = W * frac;
                spec.addBlobQ({rx, y0, Z + 0.5 * s}, {5.8 * s, 3.0 * s, 3.0 * s}, 2.8 * s, true, true);
                spec.addThornQ({rx - 1.5 * s, y0 - 0.6 * s, Z + 0.7 * s},
                               {rx + 8.0 * s, y0 - 5.5 * s, Z + 1.3 * s},
                               {rx + 18.5 * s, std::max(1.5, y0 - 10.0 * s), Z + 0.2},
                               2.2 * s, 0.16, 2.5 * s, true, true);
                spec.addThornQ({rx + 2.0 * s, y0 + 0.8 * s, Z + 0.6 * s},
                               {rx + 10.5 * s, y0 + 5.0 * s, Z + 1.1 * s},
                               {rx + 18.0 * s, y0 + 8.5 * s, Z + 0.2},
                               1.85 * s, 0.16, 2.2 * s, true, true);
            }
            // Swept barbs along left/right vertical rails
            for (double frac : {0.18, 0.34, 0.50}) {
                double ry = H * frac;
                bool   mirY = (frac < 0.49);
                spec.addBlobQ({x0, ry, Z + 0.5 * s}, {3.0 * s, 5.8 * s, 3.0 * s}, 2.8 * s, true, mirY);
                spec.addThornQ({x0 - 0.6 * s, ry - 1.5 * s, Z + 0.7 * s},
                               {x0 - 5.5 * s, ry + 8.0 * s, Z + 1.3 * s},
                               {std::max(1.5, x0 - 10.0 * s), ry + 18.5 * s, Z + 0.2},
                               2.2 * s, 0.16, 2.5 * s, true, mirY);
                spec.addThornQ({x0 + 0.8 * s, ry + 2.0 * s, Z + 0.6 * s},
                               {x0 + 5.0 * s, ry + 10.5 * s, Z + 1.1 * s},
                               {x0 + 8.5 * s, ry + 18.0 * s, Z + 0.2},
                               1.85 * s, 0.16, 2.2 * s, true, mirY);
            }
            if (addTopCrest) {
                spec.addBlobQ({cx, y0 - 1.5 * s, Z + 0.9 * s}, {8.5 * s, 4.0 * s, 3.5 * s}, 3.4 * s, false, true);
                spec.addThornQ({cx, y0 - 1.5 * s, Z + 1.0 * s}, {cx, y0 - 6.0 * s, Z + 1.6 * s}, {cx, 1.5, Z + 0.2},
                               2.8 * s, 0.18, 3.0 * s, false, true);
                spec.addThornQ({cx - 4.0 * s, y0 - 1.5 * s, Z + 0.8 * s},
                               {cx - 16.0 * s, y0 - 6.5 * s, Z + 1.4 * s},
                               {cx - 29.0 * s, std::max(1.5, y0 - 10.5 * s), Z + 0.2},
                               2.2 * s, 0.17, 2.6 * s, true, true);
                spec.gems.push_back({cx, y0 - 1.0 * s, 3.4 * s});
            }
        }
    }

    double sdGlass2D(double x, double y) const {
        double cx = W * 0.5, cy = H * 0.5;
        double bx = cx - insetX - cornerR;
        double by = cy - insetY - cornerR;
        double qx = std::abs(x - cx) - bx;
        double qy = std::abs(y - cy) - by;
        double out = std::sqrt(std::max(qx, 0.0) * std::max(qx, 0.0) + std::max(qy, 0.0) * std::max(qy, 0.0));
        double in  = std::min(std::max(qx, qy), 0.0);
        return out + in - cornerR;
    }

    double evalMetal(const Vec3& p) const {
        double g2d = sdGlass2D(p.x, p.y);
        // For 9-slice pieces, keep middle rail uniform so BorderImage stretch is 100% seamless!
        double undul = 0.0;
        if (ornateMidEdges) {
            undul = 0.34 * std::sin(p.x * 0.11 + p.y * 0.09) + 0.22 * std::cos((p.x - p.y) * 0.16);
        }
        double rxy   = railRXY + undul;
        double rz    = railRZ + undul * 0.8;
        double dz    = (p.z - railZ) * (rxy / rz);
        double rNorm = std::sqrt(g2d * g2d + dz * dz);
        double ridge = std::pow(std::pow(std::abs(g2d) + 1e-6, 1.62) + std::pow(std::abs(dz) + 1e-6, 1.62), 1.0 / 1.62);
        double d     = mixd(rNorm, ridge, 0.28) - rxy;

        for (const auto& b : spec.blobs) {
            double db = sdBlob(p, b);
            if (db < d + b.blendK) d = smin(d, db, b.blendK);
        }
        for (const auto& th : spec.thorns) {
            double dt = sdThorn(p, th);
            if (dt < d + th.blendK) d = smin(d, dt, th.blendK);
        }
        return d;
    }
};

// ============================================================================
// Scene 2: Vertical Molten Chrome Notification Medallion (104x146)
// ============================================================================
struct NotifMedallionScene {
    PieceSpec spec;
    double    cx = 52.0, cy = 73.0, R = 29.5;

    NotifMedallionScene() {
        spec.w          = 104;
        spec.h          = 146;
        spec.accentGlow = 0.58;
        spec.glassAlpha = 0.94;
        const double Z  = 4.6;

        // Top & bottom towering molten spire knuckles + vertical spears
        spec.addBlobQ({cx, cy - R, Z + 1.0}, {6.2, 5.2, 4.0}, 3.6, false, true);
        spec.addThornQ({cx, cy - R + 2.0, Z + 1.1}, {cx, 24.0, Z + 2.0}, {cx, 3.0, Z + 0.3},
                       4.2, 0.22, 3.8, false, true);
        // Sweeping crown wing talons flanking the top & bottom spires
        spec.addThornQ({cx - 5.0, cy - R + 1.0, Z + 0.9}, {28.0, 26.0, Z + 1.8}, {14.0, 14.0, Z + 0.3},
                       3.2, 0.20, 3.4, true, true);
        spec.addThornQ({cx - 14.0, cy - R + 5.0, Z + 0.8}, {18.0, 36.0, Z + 1.5}, {7.0, 34.0, Z + 0.3},
                       2.7, 0.18, 3.0, true, true);
        spec.addThornQ({cx - 24.0, cy - 15.0, Z + 0.7}, {12.0, 48.0, Z + 1.4}, {5.0, 56.0, Z + 0.3},
                       2.4, 0.18, 2.8, true, true);

        // Equatorial left & right molten dagger points
        spec.addBlobQ({cx - R, cy, Z + 0.9}, {4.8, 5.2, 3.6}, 3.2, true, false);
        spec.addThornQ({cx - R + 2.0, cy, Z + 1.0}, {12.0, cy, Z + 1.7}, {2.5, cy, Z + 0.2},
                       3.3, 0.20, 3.2, true, false);

        // Subtle inward gothic claws framing the bezel
        spec.addThornQ({cx - 18.0, cy - 22.0, Z + 0.5}, {cx - 14.0, cy - 17.0, Z + 0.9}, {cx - 12.0, cy - 12.0, Z + 0.2},
                       1.6, 0.16, 2.2, true, true);
    }

    double sdGlass2D(double x, double y) const {
        double dx = x - cx, dy = y - cy;
        double r  = std::sqrt(dx * dx + dy * dy);
        double a  = std::atan2(dy, dx);
        return r - (R + 1.1 * std::cos(4.0 * a));
    }

    double evalMetal(const Vec3& p) const {
        double g2d   = sdGlass2D(p.x, p.y);
        double ang   = std::atan2(p.y - cy, p.x - cx);
        double undul = 0.40 * std::sin(ang * 8.0) + 0.25 * std::cos(ang * 4.0);
        double rxy   = 2.65 + undul;
        double rz    = 3.00 + undul * 0.8;
        double dz    = (p.z - 4.6) * (rxy / rz);
        double rNorm = std::sqrt(g2d * g2d + dz * dz);
        double ridge = std::pow(std::pow(std::abs(g2d) + 1e-6, 1.62) + std::pow(std::abs(dz) + 1e-6, 1.62), 1.0 / 1.62);
        double d     = mixd(rNorm, ridge, 0.28) - rxy;

        for (const auto& b : spec.blobs) {
            double db = sdBlob(p, b);
            if (db < d + b.blendK) d = smin(d, db, b.blendK);
        }
        for (const auto& th : spec.thorns) {
            double dt = sdThorn(p, th);
            if (dt < d + th.blendK) d = smin(d, dt, th.blendK);
        }
        return d;
    }
};

// ============================================================================
// Scene 3: Chamfered Lancet Liquid-Chrome Capsule (Buttons, Rofi Input/Selected, Hyprlock Input)
// ============================================================================
struct CapsuleFrameScene {
    PieceSpec spec;
    double    W, H, yTop, xTip, chamferX, railRXY, railRZ, railZ;

    CapsuleFrameScene(int w, int h, double yT, double xT, double chX, double rXY,
                      double accentGlow, double glassAlpha, double fillBoost, int midClusters, bool withWingSpears) {
        spec.w              = w;
        spec.h              = h;
        W                   = double(w);
        H                   = double(h);
        yTop                = yT;
        xTip                = xT;
        chamferX            = chX;
        railRXY             = rXY;
        railRZ              = rXY * 1.15;
        railZ               = railRZ + 1.2;
        spec.accentGlow     = accentGlow;
        spec.glassAlpha     = glassAlpha;
        spec.glassFillBoost = fillBoost;

        const double Z  = railZ;
        const double cx = W * 0.5;
        const double cy = H * 0.5;
        const double s  = railRXY / 2.0;

        // Left & right lancet knuckles + spears
        spec.addBlobQ({xTip + 2.0 * s, cy, Z + 0.6 * s}, {3.8 * s, 3.8 * s, 3.0 * s}, 2.6 * s, true, false);
        spec.addThornQ({xTip + 3.0 * s, cy, Z + 0.8 * s}, {xTip * 0.45, cy, Z + 1.3 * s}, {1.5, cy, Z + 0.2},
                       2.7 * s, 0.17, 2.8 * s, true, false);

        if (withWingSpears) {
            spec.addThornQ({xTip + 6.0 * s, cy - 3.0 * s, Z + 0.7 * s},
                           {xTip * 0.62, cy - 8.5 * s, Z + 1.4 * s},
                           {xTip * 0.28, cy - 18.0 * s, Z + 0.2},
                           2.2 * s, 0.16, 2.6 * s, true, true);
        }

        // Corner knuckles + diagonal horns + swept spurs
        spec.addBlobQ({chamferX + 1.0 * s, yTop + 0.4 * s, Z + 0.7 * s}, {4.2 * s, 3.2 * s, 2.9 * s}, 2.8 * s, true, true);
        spec.addThornQ({chamferX + 1.0 * s, yTop + 0.5 * s, Z + 0.8 * s},
                       {chamferX - 4.8 * s, yTop - 3.4 * s, Z + 1.4 * s},
                       {std::max(1.5, chamferX - 11.0 * s), 1.5, Z + 0.2},
                       2.5 * s, 0.16, 2.6 * s, true, true);
        spec.addThornQ({chamferX + 3.5 * s, yTop - 0.4 * s, Z + 0.6 * s},
                       {chamferX + 11.5 * s, yTop - 4.4 * s, Z + 1.2 * s},
                       {chamferX + 21.5 * s, 1.8, Z + 0.2},
                       2.0 * s, 0.15, 2.4 * s, true, true);

        if (midClusters >= 1) {
            // Central crest
            spec.addBlobQ({cx, yTop - 1.4 * s, Z + 0.7 * s}, {6.4 * s, 3.0 * s, 2.9 * s}, 2.8 * s, false, true);
            spec.addThornQ({cx, yTop - 1.2 * s, Z + 0.8 * s}, {cx, yTop - 4.8 * s, Z + 1.3 * s}, {cx, 1.2, Z + 0.2},
                           2.3 * s, 0.16, 2.5 * s, false, true);
            spec.addThornQ({cx - 3.5 * s, yTop - 1.4 * s, Z + 0.7 * s},
                           {cx - 12.5 * s, yTop - 5.2 * s, Z + 1.2 * s},
                           {cx - 23.0 * s, 1.6, Z + 0.2},
                           1.95 * s, 0.15, 2.3 * s, true, true);

            double span = (cx - 26.0 * s) - (chamferX + 22.0 * s);
            if (span > 16.0) {
                for (int i = 1; i <= midClusters; ++i) {
                    double rx = chamferX + 22.0 * s + span * (double(i) / double(midClusters + 1));
                    spec.addBlobQ({rx, yTop, Z + 0.5 * s}, {4.8 * s, 2.5 * s, 2.6 * s}, 2.4 * s, true, true);
                    spec.addThornQ({rx - 1.0 * s, yTop - 0.5 * s, Z + 0.6 * s},
                                   {rx + 6.5 * s, yTop - 4.4 * s, Z + 1.2 * s},
                                   {rx + 15.5 * s, 1.6, Z + 0.2},
                                   1.95 * s, 0.15, 2.3 * s, true, true);
                }
            }
        }
    }

    double sdGlass2D(double x, double y) const {
        double cx    = W * 0.5, cy = H * 0.5;
        double ax    = std::abs(x - cx), ay = std::abs(y - cy);
        double halfH = cy - yTop;
        double halfW = cx - xTip;
        double flatX = cx - chamferX;
        double dTop  = ay - halfH;
        double bx = halfW - flatX, by = -halfH;
        double blen = std::sqrt(bx * bx + by * by);
        double nx = -by / blen, ny = bx / blen;
        double dBev = (ax - halfW) * nx + ay * ny;
        double k    = 2.4;
        double h    = clampd(0.5 + 0.5 * (dBev - dTop) / k, 0.0, 1.0);
        return mixd(dTop, dBev, h) + k * h * (1.0 - h);
    }

    double evalMetal(const Vec3& p) const {
        double g2d   = sdGlass2D(p.x, p.y);
        double undul = 0.22 * std::sin(p.x * 0.16);
        double rxy   = railRXY + undul;
        double rz    = railRZ + undul * 0.8;
        double dz    = (p.z - railZ) * (rxy / rz);
        double rNorm = std::sqrt(g2d * g2d + dz * dz);
        double ridge = std::pow(std::pow(std::abs(g2d) + 1e-6, 1.62) + std::pow(std::abs(dz) + 1e-6, 1.62), 1.0 / 1.62);
        double d     = mixd(rNorm, ridge, 0.28) - rxy;

        for (const auto& b : spec.blobs) {
            double db = sdBlob(p, b);
            if (db < d + b.blendK) d = smin(d, db, b.blendK);
        }
        for (const auto& th : spec.thorns) {
            double dt = sdThorn(p, th);
            if (dt < d + th.blendK) d = smin(d, dt, th.blendK);
        }
        return d;
    }
};

// ============================================================================
// Scene 4: Sculpted 3D Liquid-Chrome Thorn Divider / Hyprlock Crest (No Glass!)
// ============================================================================
struct OrnamentScene {
    PieceSpec spec;

    // mode 0 = slim divider, mode 1 = lush thorn divider with central jewel, mode 2 = royal Hyprlock crown crest
    OrnamentScene(int w, int h, int mode) {
        spec.w        = w;
        spec.h        = h;
        spec.hasGlass = false;
        double W = double(w), H = double(h);
        double cx = W * 0.5, cy = H * 0.5;
        double Z = 4.2;

        if (mode == 0) {
            // Slim liquid-chrome tapered thorn divider
            spec.addBlobQ({cx, cy, Z + 0.6}, {9.0, 3.2, 3.2}, 3.0, false, false);
            spec.addThornQ({cx, cy, Z + 0.7}, {cx * 0.5, cy, Z + 0.9}, {4.0, cy, Z + 0.2}, 2.3, 0.18, 2.8, true, false);
            spec.addThornQ({cx, cy, Z + 0.8}, {cx, cy - 3.5, Z + 1.2}, {cx, 2.0, Z + 0.2}, 2.1, 0.16, 2.4, false, true);
            for (double f : {0.22, 0.36}) {
                double rx = W * f;
                spec.addThornQ({rx, cy, Z + 0.4}, {rx - 9.0, cy - 4.0, Z + 0.9}, {rx - 18.0, 2.2, Z + 0.2},
                               1.55, 0.14, 2.2, true, true);
            }
        } else if (mode == 1) {
            // Lush Rofi/Hyprlock thorny vine divider with central sculpted crest & accent gem
            spec.addBlobQ({cx, cy, Z + 1.0}, {12.0, 5.2, 4.2}, 3.6, false, false);
            spec.addThornQ({cx, cy, Z + 0.8}, {cx * 0.55, cy, Z + 1.0}, {4.0, cy, Z + 0.2}, 2.8, 0.20, 3.2, true, false);
            // Central vertical diamond spears
            spec.addThornQ({cx, cy, Z + 1.0}, {cx, cy - 6.0, Z + 1.5}, {cx, 1.8, Z + 0.2}, 2.8, 0.18, 3.0, false, true);
            // Flanking swept crown talons
            spec.addThornQ({cx - 6.0, cy, Z + 0.8}, {cx - 18.0, cy - 7.5, Z + 1.4}, {cx - 32.0, 2.2, Z + 0.2},
                           2.3, 0.16, 2.8, true, true);
            for (double f : {0.16, 0.28, 0.38}) {
                double rx = W * f;
                spec.addBlobQ({rx, cy, Z + 0.4}, {5.0, 2.6, 2.6}, 2.4, true, false);
                spec.addThornQ({rx + 2.0, cy, Z + 0.6}, {rx - 8.5, cy - 5.5, Z + 1.2}, {rx - 20.0, 2.4, Z + 0.2},
                               1.95, 0.15, 2.4, true, true);
            }
            spec.gems.push_back({cx, cy, 4.2});
        } else {
            // Mode 2: Royal Hyprlock Top Cathedral Liquid-Chrome Crown Crest (460x84)
            double by = cy + 6.0;
            spec.addBlobQ({cx, by, Z + 1.5}, {18.0, 9.0, 6.2}, 5.0, false, false);
            // Grand central upward gothic spire + downward dagger
            spec.addThornQ({cx, by - 2.0, Z + 1.6}, {cx, 24.0, Z + 2.6}, {cx, 3.0, Z + 0.3}, 5.5, 0.22, 4.8, false, false);
            spec.addThornQ({cx, by + 2.0, Z + 1.2}, {cx, by + 16.0, Z + 1.8}, {cx, H - 4.0, Z + 0.3}, 4.2, 0.20, 4.2, false, false);

            // Sweeping left & right liquid-chrome wing briers
            spec.addThornQ({cx - 8.0, by, Z + 1.3}, {cx - 75.0, by - 14.0, Z + 2.0}, {10.0, by + 2.0, Z + 0.3},
                           4.6, 0.22, 4.5, true, false);
            // Dramatic rising inner crown antlers
            spec.addThornQ({cx - 14.0, by - 3.0, Z + 1.2}, {cx - 34.0, 22.0, Z + 2.2}, {cx - 56.0, 8.0, Z + 0.3},
                           3.9, 0.20, 4.2, true, false);
            spec.addThornQ({cx - 26.0, by - 4.0, Z + 1.0}, {cx - 64.0, 24.0, Z + 1.9}, {cx - 98.0, 10.0, Z + 0.3},
                           3.3, 0.18, 3.8, true, false);
            // Sweeping outer wing talons (up & down)
            spec.addThornQ({cx - 66.0, by - 6.0, Z + 1.0}, {cx - 108.0, 24.0, Z + 1.7}, {cx - 148.0, 12.0, Z + 0.3},
                           3.0, 0.18, 3.4, true, false);
            spec.addThornQ({cx - 110.0, by - 4.0, Z + 0.8}, {cx - 154.0, 28.0, Z + 1.5}, {cx - 196.0, 20.0, Z + 0.3},
                           2.6, 0.17, 3.0, true, false);
            // Lower counter-barbs for baroque balance
            spec.addThornQ({cx - 24.0, by + 2.0, Z + 1.0}, {cx - 52.0, by + 16.0, Z + 1.6}, {cx - 78.0, H - 7.0, Z + 0.3},
                           3.0, 0.18, 3.5, true, false);
            spec.addThornQ({cx - 82.0, by - 2.0, Z + 0.8}, {cx - 116.0, by + 14.0, Z + 1.4}, {cx - 148.0, H - 10.0, Z + 0.3},
                           2.5, 0.17, 3.0, true, false);

            spec.gems.push_back({cx, by - 1.0, 5.8});
        }
    }

    double sdGlass2D(double, double) const { return 1e5; }

    double evalMetal(const Vec3& p) const {
        double d = 1e5;
        for (const auto& b : spec.blobs) {
            double db = sdBlob(p, b);
            if (db < d + b.blendK) d = (d > 1e4) ? db : smin(d, db, b.blendK);
        }
        for (const auto& th : spec.thorns) {
            double dt = sdThorn(p, th);
            if (dt < d + th.blendK) d = (d > 1e4) ? dt : smin(d, dt, th.blendK);
        }
        return d;
    }
};

// ============================================================================
// Raymarcher + Glass + Gem + Optional Cathedral Backdrop Compositor
// ============================================================================
struct RGBA { double r = 0, g = 0, b = 0, a = 0; };

static inline RGBA over(const RGBA& fg, const RGBA& bg) {
    double outA = fg.a + bg.a * (1.0 - fg.a);
    if (outA < 1e-6) return {};
    return {
        (fg.r * fg.a + bg.r * bg.a * (1.0 - fg.a)) / outA,
        (fg.g * fg.a + bg.g * bg.a * (1.0 - fg.a)) / outA,
        (fg.b * fg.a + bg.b * bg.a * (1.0 - fg.a)) / outA,
        outA,
    };
}

template <typename SceneT>
static Vec3 calcNormal(const Vec3& p, const SceneT& sc) {
    constexpr double e = 0.06;
    return normalize({
        sc.evalMetal({p.x + e, p.y, p.z}) - sc.evalMetal({p.x - e, p.y, p.z}),
        sc.evalMetal({p.x, p.y + e, p.z}) - sc.evalMetal({p.x, p.y - e, p.z}),
        sc.evalMetal({p.x, p.y, p.z + e}) - sc.evalMetal({p.x, p.y, p.z - e}),
    });
}

template <typename SceneT>
static double calcAO(const Vec3& p, const Vec3& n, const SceneT& sc) {
    double occ = 0.0, sca = 1.0;
    for (int i = 1; i <= 4; ++i) {
        double h = 0.65 * i;
        occ += (h - sc.evalMetal(p + n * h)) * sca;
        sca *= 0.60;
    }
    return clampd(1.0 - 0.18 * occ, 0.25, 1.0);
}

template <typename SceneT>
static double calcDropShadow(double x, double y, const SceneT& sc) {
    Vec3   ro = {x, y, 0.2}, ld = normalize({-0.32, -0.38, 0.87});
    double res = 1.0, t = 0.5;
    for (int i = 0; i < 16; ++i) {
        double d = sc.evalMetal(ro + ld * t);
        if (d < 0.04) return 0.0;
        res = std::min(res, 2.8 * d / t);
        t += clampd(d, 0.35, 2.2);
        if (t > 18.0) break;
    }
    return clampd(res, 0.0, 1.0);
}

template <typename SceneT>
static RGBA shadePixel(double x, double y, const SceneT& sc, FinishStyle style, const RGBA* backdropPx) {
    const auto& sp = sc.spec;
    RGBA        bg{};

    if (sp.hasGlass) {
        double g2d = sc.sdGlass2D(x, y);
        if (g2d < 5.5) {
            double outerSh = (1.0 - smoothstep(-0.5, 5.2, g2d)) * 0.45;
            bg             = {0.015, 0.015, 0.025, outerSh};
        }
        if (g2d < 1.0) {
            double insideMask = 1.0 - smoothstep(-0.6, 0.6, g2d);
            double edgeDepth  = clampd(-g2d / 18.0, 0.0, 1.0);
            double edgeRim    = 1.0 - smoothstep(0.0, 1.0, edgeDepth);

            Vec3 obsidianCore = {0.032, 0.032, 0.046};
            Vec3 obsidianEdge = {0.068, 0.068, 0.092};
            Vec3 accentEdge   = styleAccentEdge(style);

            Vec3 edgeCol = mix3(obsidianEdge, accentEdge, sp.accentGlow);
            Vec3 glass   = mix3(obsidianCore, edgeCol, std::pow(edgeRim, 1.3) * 0.88);

            if (sp.glassFillBoost > 0.0) {
                glass = mix3(glass, accentEdge * 1.35, sp.glassFillBoost);
            }

            if (backdropPx) {
                // Blend moody darkened cathedral texture underneath glass tint
                Vec3 tex = {backdropPx->r * 0.52, backdropPx->g * 0.50, backdropPx->b * 0.54};
                glass    = mix3(tex, glass, 0.48 + 0.42 * edgeRim);
            }

            double innerShadow = smoothstep(0.0, 4.0, -g2d);
            glass              = glass * mixd(0.42, 1.0, innerShadow);

            bg = over({glass.x, glass.y, glass.z, sp.glassAlpha * insideMask}, bg);
        }
    }

    // Raymarch 3D Molten Liquid Chrome
    Vec3   ro = {x, y, 18.0}, rd = {0.0, 0.0, -1.0};
    double t = 0.0;
    bool   hit = false;
    for (int i = 0; i < 52; ++i) {
        double d = sc.evalMetal(ro + rd * t);
        if (d < 0.024) { hit = true; break; }
        t += d * 0.86;
        if (t > 19.5) break;
    }

    RGBA res = bg;
    if (hit) {
        Vec3   p  = ro + rd * t;
        Vec3   N  = calcNormal(p, sc);
        Vec3   V  = {0.0, 0.0, 1.0};
        Vec3   R  = reflect3(-V, N);
        double ao = calcAO(p, N, sc);

        Vec3 refCol = sampleStudioEnv(R, style);
        {
            Vec3   rro = p + N * 0.18;
            double rt  = 0.1;
            bool   rhit = false;
            for (int i = 0; i < 18; ++i) {
                double rd2 = sc.evalMetal(rro + R * rt);
                if (rd2 < 0.06) { rhit = true; break; }
                rt += rd2 * 0.9;
                if (rt > 20.0) break;
            }
            if (rhit) {
                Vec3 rp2 = rro + R * rt;
                Vec3 N2  = calcNormal(rp2, sc);
                refCol   = sampleStudioEnv(reflect3(R, N2), style) * 0.62;
            }
        }

        double ndotv      = clampd(dot(N, V), 0.0, 1.0);
        double fresnel    = 0.78 + 0.22 * std::pow(1.0 - ndotv, 4.0);
        double rimOutline = smoothstep(0.0, 0.28, ndotv);
        Vec3   col        = refCol * (fresnel * ao * mixd(0.42, 1.0, rimOutline));

        Vec3   L1   = normalize({-0.55, -0.58, 0.60});
        double spec = std::pow(clampd(dot(N, normalize(L1 + V)), 0.0, 1.0), 48.0);
        col         = col + Vec3{1.15, 1.20, 1.30} * spec * 0.85;

        RGBA metal = {
            std::pow(tonemap(col.x), 1.0 / 1.08),
            std::pow(tonemap(col.y), 1.0 / 1.08),
            std::pow(tonemap(col.z), 1.0 / 1.08),
            1.0,
        };
        res = over(metal, res);
    } else {
        double vis = calcDropShadow(x, y, sc);
        double sh  = (1.0 - vis) * 0.50;
        if (sh > 0.005)
            res = over({0.02, 0.025, 0.04, sh}, res);
    }

    // Embedded 3D Accent Gems
    Vec3 gCol = styleGemBright(style);
    for (const auto& gm : sp.gems) {
        double dx = x - gm.x, dy = y - gm.y;
        double r = std::sqrt(dx * dx + dy * dy);
        if (r < gm.r * 3.0) {
            double glow = std::exp(-std::pow(r / (gm.r * 1.45), 2.0)) * 0.58;
            res         = over({gCol.x, gCol.y, gCol.z, glow}, res);
        }
        if (r < gm.r + 0.4) {
            double mask = 1.0 - smoothstep(gm.r - 0.5, gm.r + 0.3, r);
            double nx = dx / gm.r, ny = dy / gm.r;
            double nz = std::sqrt(std::max(0.0, 1.0 - nx * nx - ny * ny));
            Vec3   N  = normalize({nx, ny, nz});
            double hi = std::pow(clampd(dot(N, normalize({-0.45, -0.55, 0.70})), 0.0, 1.0), 14.0);
            Vec3   c  = mix3(gCol * 0.35, gCol, nz) + Vec3{1.0, 0.85, 0.88} * hi;
            res       = over({clampd(c.x, 0, 1), clampd(c.y, 0, 1), clampd(c.z, 0, 1), mask}, res);
        }
    }

    return res;
}

template <typename SceneT>
static void renderPiece(const std::string& outPath, const SceneT& sc, int scale, int ssaa,
                        FinishStyle style, const std::string& backdropPng = "") {
    const int        W    = sc.spec.w * scale;
    const int        H    = sc.spec.h * scale;
    cairo_surface_t* surf = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, W, H);
    uint8_t*         data = cairo_image_surface_get_data(surf);
    int              strd = cairo_image_surface_get_stride(surf);

    // Optional scaled backdrop image (for Rofi cathedral window-bg)
    cairo_surface_t* bgSurf = nullptr;
    uint8_t*         bgData = nullptr;
    int              bgStrd = 0;
    if (!backdropPng.empty() && fs::exists(backdropPng)) {
        cairo_surface_t* raw = cairo_image_surface_create_from_png(backdropPng.c_str());
        if (cairo_surface_status(raw) == CAIRO_STATUS_SUCCESS) {
            int rw = cairo_image_surface_get_width(raw);
            int rh = cairo_image_surface_get_height(raw);
            bgSurf = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, W, H);
            cairo_t* cr = cairo_create(bgSurf);
            double   scCover = std::max(double(W) / rw, double(H) / rh);
            double   ox      = (W - rw * scCover) * 0.5;
            double   oy      = (H - rh * scCover) * 0.5;
            cairo_translate(cr, ox, oy);
            cairo_scale(cr, scCover, scCover);
            cairo_set_source_surface(cr, raw, 0, 0);
            cairo_paint(cr);
            cairo_destroy(cr);
            cairo_surface_flush(bgSurf);
            bgData = cairo_image_surface_get_data(bgSurf);
            bgStrd = cairo_image_surface_get_stride(bgSurf);
        }
        cairo_surface_destroy(raw);
    }

    const double invScale = 1.0 / double(scale);
    const double invSS    = 1.0 / double(ssaa);
    const double invCount = 1.0 / double(ssaa * ssaa);

#pragma omp parallel for schedule(dynamic, 4)
    for (int py = 0; py < H; ++py) {
        uint32_t* row   = reinterpret_cast<uint32_t*>(data + py * strd);
        uint32_t* bgRow = bgData ? reinterpret_cast<uint32_t*>(bgData + py * bgStrd) : nullptr;
        for (int px = 0; px < W; ++px) {
            RGBA        bdPx{};
            const RGBA* bdPtr = nullptr;
            if (bgRow) {
                uint32_t p = bgRow[px];
                bdPx.r     = ((p >> 16) & 0xFF) / 255.0;
                bdPx.g     = ((p >> 8) & 0xFF) / 255.0;
                bdPx.b     = (p & 0xFF) / 255.0;
                bdPx.a     = 1.0;
                bdPtr      = &bdPx;
            }
            double pr = 0, pg = 0, pb = 0, pa = 0;
            for (int sy = 0; sy < ssaa; ++sy) {
                double ly = (py + (sy + 0.5) * invSS) * invScale;
                for (int sx = 0; sx < ssaa; ++sx) {
                    double lx = (px + (sx + 0.5) * invSS) * invScale;
                    RGBA   c  = shadePixel(lx, ly, sc, style, bdPtr);
                    pr += c.r * c.a;
                    pg += c.g * c.a;
                    pb += c.b * c.a;
                    pa += c.a;
                }
            }
            pr *= invCount; pg *= invCount; pb *= invCount; pa *= invCount;
            auto     toU8 = [](double v) -> uint32_t { return static_cast<uint32_t>(std::round(clampd(v, 0.0, 1.0) * 255.0)); };
            uint32_t a8 = toU8(pa);
            row[px]     = (a8 << 24) | (toU8(std::min(pr, pa)) << 16) | (toU8(std::min(pg, pa)) << 8) | toU8(std::min(pb, pa));
        }
    }

    cairo_surface_mark_dirty(surf);
    cairo_surface_write_to_png(surf, outPath.c_str());
    cairo_surface_destroy(surf);
    if (bgSurf) cairo_surface_destroy(bgSurf);
    std::cout << "rendered " << outPath << " (" << W << "x" << H << ")\n";
}

int main(int argc, char** argv) {
    std::string target   = "quickshell";
    std::string outDir   = "out";
    std::string styleStr = "chrome";
    std::string backdrop = "";
    int         scale    = 2;
    int         ssaa     = 2;

    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        if (a == "--target" && i + 1 < argc) target = argv[++i];
        else if (a == "--out" && i + 1 < argc) outDir = argv[++i];
        else if (a == "--style" && i + 1 < argc) styleStr = argv[++i];
        else if (a == "--backdrop" && i + 1 < argc) backdrop = argv[++i];
        else if (a == "--scale" && i + 1 < argc) scale = std::stoi(argv[++i]);
        else if (a == "--ssaa" && i + 1 < argc) ssaa = std::stoi(argv[++i]);
    }

    FinishStyle style = parseStyle(styleStr);
    fs::create_directories(outDir);

    if (target == "quickshell") {
        // QtQuick BorderImage maps border.* 1:1 in source pixels, so 9-slice frames render at 1x with high SSAA
        int qs9SSAA = std::max(ssaa, 3);
        renderPiece(outDir + "/card-frame.png",
                    RectFrameScene(380, 160, 12.0, 12.0, 8.0, 2.35, 2.7, 0.38, 0.94, false, false),
                    1, qs9SSAA, style);
        renderPiece(outDir + "/card-frame-critical.png",
                    RectFrameScene(380, 160, 12.0, 12.0, 8.0, 2.35, 2.7, 1.0, 0.96, false, false),
                    1, qs9SSAA, style);
        // Signature vertical liquid-chrome notification medallion (regular Image, 2x HiDPI)
        renderPiece(outDir + "/notif-medallion.png",
                    NotifMedallionScene(),
                    scale, ssaa, style);
        // 9-slice Gothic liquid-chrome action buttons (1x source pixels for exact BorderImage borders)
        renderPiece(outDir + "/button-frame.png",
                    CapsuleFrameScene(160, 34, 5.5, 4.5, 13.0, 1.50, 0.25, 0.92, 0.0, 0, false),
                    1, qs9SSAA, style);
        renderPiece(outDir + "/button-frame-hover.png",
                    CapsuleFrameScene(160, 34, 5.5, 4.5, 13.0, 1.60, 1.0, 0.95, 0.45, 0, false),
                    1, qs9SSAA, style);
        // Calendar "Today" highlight frame (regular Image, 2x HiDPI)
        renderPiece(outDir + "/today-frame.png",
                    CapsuleFrameScene(44, 32, 4.8, 3.8, 9.5, 1.45, 1.0, 0.94, 0.55, 0, false),
                    scale, ssaa, style);
        // Floating Volume/Brightness OSD Liquid-Chrome Capsule (344x74 @ 2x HiDPI)
        renderPiece(outDir + "/osd-frame.png",
                    CapsuleFrameScene(344, 74, 11.0, 15.0, 36.0, 2.35, 0.68, 0.93, 0.0, 1, true),
                    scale, ssaa, style);
    } else if (target == "rofi") {
        // Rofi uses 1x pixel-exact background-images (scale=1, ssaa=2 is razor sharp and super fast!)
        renderPiece(outDir + "/window-bg.png",
                    RectFrameScene(520, 690, 18.0, 18.0, 12.0, 3.1, 3.5, 0.42, 0.95, true, true),
                    1, ssaa, style, backdrop);
        renderPiece(outDir + "/inputbar-bg.png",
                    CapsuleFrameScene(436, 48, 8.2, 6.0, 18.0, 1.95, 0.36, 0.92, 0.0, 1, false),
                    1, ssaa, style);
        renderPiece(outDir + "/divider-top.png",
                    OrnamentScene(436, 28, 1),
                    1, ssaa, style);
        renderPiece(outDir + "/divider-bottom.png",
                    OrnamentScene(436, 20, 0),
                    1, ssaa, style);
        renderPiece(outDir + "/selected-bg.png",
                    CapsuleFrameScene(436, 42, 7.0, 5.5, 17.0, 1.65, 1.0, 0.90, 0.58, 0, false),
                    1, ssaa, style);
    } else if (target == "hyprlock") {
        // Hyprlock high-DPI liquid-chrome sculptural overlays
        renderPiece(outDir + "/crest.png",
                    OrnamentScene(460, 84, 2),
                    scale, ssaa, style);
        renderPiece(outDir + "/divider.png",
                    OrnamentScene(380, 32, 1),
                    scale, ssaa, style);
        renderPiece(outDir + "/input-frame.png",
                    CapsuleFrameScene(408, 88, 13.0, 18.0, 42.0, 2.65, 0.62, 0.88, 0.0, 1, true),
                    scale, ssaa, style);
    }

    return 0;
}
