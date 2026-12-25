#include "raw.hpp"

#define STBTT_assert(x) ((x) ? (void)0 : throw Failure("this font is broken"))
#define STB_TRUETYPE_IMPLEMENTATION
#include <stb_truetype.h>

#include <algorithm>
#include <cmath>
#include <cstring>
#include <iostream>
#include <memory>

namespace fs = std::filesystem;

namespace {
uint32_t wide(const Bytes& bytes, size_t at) {
    if (at + 4 > bytes.size()) throw Failure("this font is cut off");
    return uint32_t(bytes[at]) << 24 | uint32_t(bytes[at + 1]) << 16 | uint32_t(bytes[at + 2]) << 8 | bytes[at + 3];
}

uint32_t narrow(const Bytes& bytes, size_t at) {
    if (at + 2 > bytes.size()) throw Failure("this font is cut off");
    return uint32_t(bytes[at]) << 8 | bytes[at + 1];
}

void push(Bytes& to, uint32_t value, int count) { for (int i = count - 1; i >= 0; i--) to.push_back(uint8_t(value >> (i * 8))); }

std::map<std::string, Bytes> tables_of(const Bytes& bytes) {
    std::map<std::string, Bytes> tables;
    const uint32_t count = narrow(bytes, 4);
    for (uint32_t i = 0; i < count; i++) {
        const size_t at = 12 + size_t(i) * 16;
        const uint32_t from = wide(bytes, at + 8), size = wide(bytes, at + 12);
        if (from > bytes.size() || size > bytes.size() - from) throw Failure("this font is cut off");
        tables[std::string(bytes.begin() + std::ptrdiff_t(at), bytes.begin() + std::ptrdiff_t(at + 4))] = Bytes(bytes.begin() + from, bytes.begin() + from + size);
    }
    return tables;
}

struct Point { int x, y; bool on; };

int whole(float value) { return std::clamp(int(std::lround(value)), -32768, 32767); }

/// A cubic curve as four quadratic ones.
void bend(std::vector<Point>& to, float x0, float y0, const stbtt_vertex& v) {
    const float x1 = v.cx, y1 = v.cy, x2 = v.cx1, y2 = v.cy1, x3 = v.x, y3 = v.y;
    const auto at = [](float a, float b, float c, float d, float t) { const float s = 1 - t; return s * s * s * a + 3 * s * s * t * b + 3 * s * t * t * c + t * t * t * d; };
    const auto way = [](float a, float b, float c, float d, float t) { const float s = 1 - t; return 3 * (s * s * (b - a) + 2 * s * t * (c - b) + t * t * (d - c)); };
    constexpr int PIECES = 4;
    for (int i = 0; i < PIECES; i++) {
        const float t0 = float(i) / PIECES, t1 = float(i + 1) / PIECES, step = (t1 - t0) / 4;
        const float ax = at(x0, x1, x2, x3, t0), ay = at(y0, y1, y2, y3, t0), bx = at(x0, x1, x2, x3, t1), by = at(y0, y1, y2, y3, t1);
        const float cx = (ax + bx) / 2 + step * (way(x0, x1, x2, x3, t0) - way(x0, x1, x2, x3, t1)), cy = (ay + by) / 2 + step * (way(y0, y1, y2, y3, t0) - way(y0, y1, y2, y3, t1));
        to.push_back({whole(cx), whole(cy), false});
        to.push_back({whole(bx), whole(by), true});
    }
}

Bytes glyph_of(const stbtt_fontinfo& font, int glyph) {
    stbtt_vertex* made = nullptr;
    const int count = stbtt_GetGlyphShape(&font, glyph, &made);
    const std::unique_ptr<stbtt_vertex, void (*)(stbtt_vertex*)> keep(made, [](stbtt_vertex* p) { stbtt_FreeShape(nullptr, p); });
    std::vector<std::vector<Point>> lines;
    float x = 0, y = 0;
    for (int i = 0; i < count; i++) {
        const stbtt_vertex& v = made[i];
        if (v.type == STBTT_vmove) lines.push_back({{v.x, v.y, true}});
        else if (lines.empty()) throw Failure("this font has a broken letter");
        else if (v.type == STBTT_vline) lines.back().push_back({v.x, v.y, true});
        else if (v.type == STBTT_vcurve) { lines.back().push_back({v.cx, v.cy, false}); lines.back().push_back({v.x, v.y, true}); }
        else bend(lines.back(), x, y, v);
        x = v.x;
        y = v.y;
    }
    for (auto& line : lines) if (line.size() > 1 && line.back().on && line.back().x == line.front().x && line.back().y == line.front().y) line.pop_back();
    lines.erase(std::remove_if(lines.begin(), lines.end(), [](const auto& line) { return line.size() < 3; }), lines.end());
    Bytes to;
    if (lines.empty()) return to;
    int low_x = 32767, low_y = 32767, high_x = -32768, high_y = -32768;
    for (const auto& line : lines) for (const Point& p : line) { low_x = std::min(low_x, p.x); low_y = std::min(low_y, p.y); high_x = std::max(high_x, p.x); high_y = std::max(high_y, p.y); }
    push(to, uint32_t(lines.size()), 2);
    for (int value : {low_x, low_y, high_x, high_y}) push(to, uint32_t(value) & 0xffff, 2);
    size_t points = 0;
    for (const auto& line : lines) { points += line.size(); push(to, uint32_t(points - 1), 2); }
    if (points > 65535) throw Failure("this font has a letter with too many points");
    push(to, 0, 2);
    for (const auto& line : lines) for (const Point& p : line) to.push_back(p.on ? 1 : 0);
    int last = 0;
    for (const auto& line : lines) for (const Point& p : line) { push(to, uint32_t(p.x - last) & 0xffff, 2); last = p.x; }
    last = 0;
    for (const auto& line : lines) for (const Point& p : line) { push(to, uint32_t(p.y - last) & 0xffff, 2); last = p.y; }
    while (to.size() % 4 != 0) to.push_back(0);
    return to;
}

Bytes joined(const std::map<std::string, Bytes>& tables) {
    Bytes to;
    push(to, 0x00010000, 4);
    push(to, uint32_t(tables.size()), 2);
    uint32_t power = 1, log = 0;
    while (power * 2 <= tables.size()) { power *= 2; log++; }
    push(to, power * 16, 2);
    push(to, log, 2);
    push(to, uint32_t(tables.size()) * 16 - power * 16, 2);
    size_t at = 12 + tables.size() * 16;
    for (const auto& [name, bytes] : tables) {
        uint32_t sum = 0;
        for (size_t i = 0; i < bytes.size(); i++) sum += uint32_t(bytes[i]) << (24 - i % 4 * 8);
        to.insert(to.end(), name.begin(), name.end());
        push(to, sum, 4);
        push(to, uint32_t(at), 4);
        push(to, uint32_t(bytes.size()), 4);
        at += (bytes.size() + 3) / 4 * 4;
    }
    for (const auto& [name, bytes] : tables) {
        to.insert(to.end(), bytes.begin(), bytes.end());
        while (to.size() % 4 != 0) to.push_back(0);
    }
    return to;
}

/// The start of a CFF table as `stbtt_InitFont` reads it, but with the true size of the table: stb_truetype itself believes each table to be 512 MB long.
stbtt_fontinfo outlines_of(const Bytes& table, uint32_t glyphs) {
    stbtt_fontinfo font{};
    font.numGlyphs = int(glyphs);
    font.cff = stbtt__new_buf(table.data(), table.size());
    stbtt__buf at = font.cff;
    stbtt__buf_skip(&at, 2);
    stbtt__buf_seek(&at, stbtt__buf_get8(&at));
    stbtt__cff_get_index(&at);
    const stbtt__buf names = stbtt__cff_get_index(&at);
    stbtt__buf about = stbtt__cff_index_get(names, 0);
    stbtt__cff_get_index(&at);
    font.gsubrs = stbtt__cff_get_index(&at);
    stbtt_uint32 kind = 2, letters = 0, parts = 0, choice = 0;
    stbtt__dict_get_ints(&about, 17, 1, &letters);
    stbtt__dict_get_ints(&about, 0x100 | 6, 1, &kind);
    stbtt__dict_get_ints(&about, 0x100 | 36, 1, &parts);
    stbtt__dict_get_ints(&about, 0x100 | 37, 1, &choice);
    font.subrs = stbtt__get_subrs(at, about);
    if (kind != 2 || letters == 0 || (parts != 0 && choice == 0)) throw Failure("this font has a kind of curves without a reader");
    if (parts != 0) {
        stbtt__buf_seek(&at, int(parts));
        font.fontdicts = stbtt__cff_get_index(&at);
        font.fdselect = stbtt__buf_range(&at, int(choice), at.size - int(choice));
    }
    stbtt__buf_seek(&at, int(letters));
    font.charstrings = stbtt__cff_get_index(&at);
    return font;
}
}

void read_font(const fs::path& from, const fs::path& to) {
    const Bytes bytes = read_file(from);
    if (bytes.size() < 12) throw Failure("this is no font");
    const uint32_t sign = wide(bytes, 0);
    if (sign != 0x00010000 && sign != 0x74727565 && sign != 0x4F54544F) throw Failure("this is no TTF or OTF font (WOFF and collections have no reader)");
    std::map<std::string, Bytes> tables = tables_of(bytes);
    const bool cubic = sign == 0x4F54544F;
    for (const char* name : {"cmap", "head", "hhea", "hmtx", "maxp", cubic ? "CFF " : "glyf"}) if (tables[name].size() < 6) throw Failure(std::string("this font has no table ") + name);
    std::cout << "glyphs " << narrow(tables["maxp"], 4) << "\n";
    if (!cubic) {
        write_file(to, bytes);
        return;
    }
    if (tables["head"].size() < 54) throw Failure("this font is cut off");
    const stbtt_fontinfo font = outlines_of(tables["CFF "], narrow(tables["maxp"], 4));
    Bytes glyphs, places;
    for (int glyph = 0; glyph < font.numGlyphs; glyph++) {
        push(places, uint32_t(glyphs.size()), 4);
        const Bytes one = glyph_of(font, glyph);
        glyphs.insert(glyphs.end(), one.begin(), one.end());
    }
    push(places, uint32_t(glyphs.size()), 4);
    tables["glyf"] = glyphs;
    tables["loca"] = places;
    tables["head"][50] = 0;
    tables["head"][51] = 1;
    Bytes most;
    push(most, 0x00010000, 4);
    push(most, uint32_t(font.numGlyphs), 2);
    for (uint32_t value : {8192u, 512u, 0u, 0u, 1u, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u}) push(most, value, 2);
    tables["maxp"] = most;
    for (const char* name : {"CFF ", "CFF2", "VORG", "DSIG"}) tables.erase(name);
    write_file(to, joined(tables));
    std::cout << "note its curves are quadratic now (OTF became TTF)\n";
}
