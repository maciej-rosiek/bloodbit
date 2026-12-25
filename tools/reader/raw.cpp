#include "raw.hpp"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <fstream>

namespace fs = std::filesystem;

std::string lower(std::string text) {
    std::transform(text.begin(), text.end(), text.begin(), [](unsigned char c) { return std::tolower(c); });
    return text;
}

void Raw::note(const std::string& text) {
    if (std::find(notes.begin(), notes.end(), text) == notes.end()) notes.push_back(text);
}

static bool within(const fs::path& root, const fs::path& path) {
    auto inside = std::mismatch(root.begin(), root.end(), path.begin(), path.end());
    return inside.first == root.end();
}

fs::path Folder::find(const fs::path& from, const std::string& given) const {
    std::string name = given;
    std::replace(name.begin(), name.end(), '\\', '/');
    const fs::path home = fs::weakly_canonical(root);
    if (!name.empty() && name[0] != '/' && name.find(':') == std::string::npos) {
        const fs::path beside = fs::weakly_canonical(from / fs::u8path(name));
        if (within(home, beside) && fs::is_regular_file(beside)) return beside;
    }
    const std::string wanted = lower(name.substr(name.find_last_of('/') + 1));
    if (wanted.empty()) return {};
    size_t tried = 0;
    std::vector<fs::path> found;
    for (const auto& one : fs::recursive_directory_iterator(home, fs::directory_options::skip_permission_denied)) {
        if (++tried > 20000) break;
        if (one.is_symlink() || !one.is_regular_file() || lower(one.path().filename().u8string()) != wanted) continue;
        found.push_back(one.path());
    }
    if (found.empty()) return {};
    return *std::min_element(found.begin(), found.end());
}

Bytes read_file(const fs::path& path) {
    std::error_code wrong;
    const auto size = fs::file_size(path, wrong);
    if (wrong) throw Failure("cannot read " + path.filename().u8string());
    if (size > MOST_BYTES) throw Failure(path.filename().u8string() + " is larger than 1 GB");
    std::ifstream file(path, std::ios::binary);
    Bytes bytes(size);
    if (!file.read(reinterpret_cast<char*>(bytes.data()), std::streamsize(size))) throw Failure("cannot read " + path.filename().u8string());
    return bytes;
}

void write_file(const fs::path& path, const Bytes& bytes) {
    std::ofstream file(path, std::ios::binary);
    if (!file.write(reinterpret_cast<const char*>(bytes.data()), std::streamsize(bytes.size()))) throw Failure("cannot write " + path.u8string());
}

namespace {
struct Pen {
    Bytes bytes;

    void raw(const void* from, size_t count) {
        const auto* first = static_cast<const uint8_t*>(from);
        bytes.insert(bytes.end(), first, first + count);
    }
    void whole(uint32_t number) { raw(&number, 4); }
    void whole(int number) { raw(&number, 4); }
    void yes(bool value) { whole(uint32_t(value)); }
    void number(float value) {
        if (!std::isfinite(value)) value = 0;
        raw(&value, 4);
    }
    template <size_t N> void numbers(const float (&values)[N]) { for (float value : values) number(value); }
    void numbers(const std::vector<float>& values) {
        whole(uint32_t(values.size()));
        for (float value : values) number(value);
    }
    void text(const std::string& text) {
        whole(uint32_t(text.size()));
        raw(text.data(), text.size());
    }
    template <typename T, typename F> void list(const T& list, F each) {
        whole(uint32_t(list.size()));
        for (const auto& one : list) each(one);
    }
};
}

void Part::shape(const std::vector<std::string>& names, const std::vector<float>& whole) {
    const size_t count = corners.size();
    for (size_t i = 0; i < count; i++) {
        bool moves = false;
        for (size_t s = 0; s < names.size(); s++) for (size_t k = 0; k < 6; k++) {
            const float value = whole[(s * count + i) * 6 + k];
            if (!std::isfinite(value)) throw Failure("a shape has numbers that are none");
            moves = moves || std::abs(value) > 1e-6f;
        }
        if (moves) moved.push_back(uint32_t(i));
    }
    if (moved.empty()) return;
    for (size_t s = 0; s < names.size(); s++) {
        Shape made{names[s], {}};
        made.moves.reserve(moved.size() * 6);
        for (uint32_t i : moved) made.moves.insert(made.moves.end(), &whole[(s * count + i) * 6], &whole[(s * count + i) * 6] + 6);
        shapes.push_back(std::move(made));
    }
}

void write_raw(const Raw& raw, const fs::path& path) {
    Pen pen;
    pen.raw("bloodraw", 8);
    pen.whole(2u);
    pen.list(raw.facts, [&](const auto& fact) { pen.text(fact.first); pen.text(fact.second); });
    pen.list(raw.notes, [&](const std::string& note) { pen.text(note); });
    pen.yes(raw.unit_known);
    pen.list(raw.pictures, [&](const Picture& one) {
        pen.text(one.name);
        for (uint32_t side : {one.width, one.height, one.first_width, one.first_height}) pen.whole(side);
        pen.yes(one.wide_range);
        pen.whole(uint32_t(one.pixels.size()));
        pen.raw(one.pixels.data(), one.pixels.size());
    });
    pen.list(raw.materials, [&](const Material& one) {
        pen.text(one.name);
        pen.numbers(one.colour);
        pen.numbers(one.emission);
        for (float value : {one.energy, one.roughness, one.metal, one.normal_depth, one.cutoff}) pen.number(value);
        for (bool value : {one.clear, one.both_sides, one.unlit, one.sharp}) pen.yes(value);
        pen.list(one.layers, [&](const Layer& layer) {
            pen.whole(uint32_t(layer.slot));
            pen.whole(layer.picture);
            pen.whole(layer.channel);
            pen.yes(layer.inverted);
            pen.whole(layer.uv);
            pen.numbers(layer.offset);
            pen.numbers(layer.scale);
            pen.number(layer.turn);
        });
    });
    pen.list(raw.parts, [&](const Part& one) {
        pen.text(one.name);
        pen.whole(one.material);
        for (bool value : {one.normals, one.uvs, one.colours, one.skinned}) pen.yes(value);
        pen.list(one.corners, [&](const Corner& corner) {
            pen.numbers(corner.place);
            pen.numbers(corner.normal);
            pen.numbers(corner.uv);
            pen.numbers(corner.uv2);
            pen.numbers(corner.colour);
            pen.numbers(corner.joints);
            pen.numbers(corner.weights);
        });
        pen.list(one.indices, [&](uint32_t index) { pen.whole(index); });
        pen.list(one.moved, [&](uint32_t index) { pen.whole(index); });
        pen.list(one.shapes, [&](const Shape& shape) { pen.text(shape.name); pen.numbers(shape.moves); });
    });
    pen.list(raw.nodes, [&](const Node& one) {
        pen.text(one.name);
        pen.whole(one.parent);
        pen.whole(one.skin);
        pen.numbers(one.place);
        pen.numbers(one.turn);
        pen.numbers(one.size);
        pen.list(one.parts, [&](int part) { pen.whole(part); });
    });
    pen.list(raw.skins, [&](const Skin& one) {
        pen.list(one.joints, [&](int joint) { pen.whole(joint); });
        pen.numbers(one.inverse);
    });
    pen.list(raw.clips, [&](const Clip& one) {
        pen.text(one.name);
        pen.number(one.length);
        pen.list(one.tracks, [&](const Track& track) {
            pen.whole(track.node);
            pen.whole(uint32_t(track.path));
            pen.whole(track.shape);
            pen.yes(track.steps);
            pen.numbers(track.times);
            pen.numbers(track.values);
        });
    });
    write_file(path, pen.bytes);
}
