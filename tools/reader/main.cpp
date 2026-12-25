#include "raw.hpp"

#include <algorithm>
#include <cstdio>
#include <iostream>

#ifndef _WIN32
#include <sys/resource.h>
#endif

namespace fs = std::filesystem;

static const char* const USAGE =
    "bloodbit-read model   FILE TO MOST_PIXELS FOLDER\n"
    "bloodbit-read picture FILE TO MOST_PIXELS\n"
    "bloodbit-read sound   FILE TO.ogg\n"
    "bloodbit-read font    FILE TO.ttf\n"
    "bloodbit-read unpack  FILE.zip FOLDER\n";

static void limit_myself() {
#ifndef _WIN32
    const rlimit none{0, 0}, seconds{180, 180}, room{rlim_t(8) << 30, rlim_t(8) << 30};
    setrlimit(RLIMIT_CORE, &none);
    setrlimit(RLIMIT_CPU, &seconds);
#ifndef __APPLE__
    setrlimit(RLIMIT_AS, &room);
#endif
#endif
}

static Raw read_model(const fs::path& path, const Folder& folder) {
    const std::string kind = lower(path.extension().u8string());
    if (kind == ".gltf" || kind == ".glb" || kind == ".vrm") return read_gltf(path, folder);
    if (kind == ".fbx" || kind == ".obj") return read_fbx(path, folder);
    if (kind == ".stl") return read_stl(path);
    if (kind == ".ply") return read_ply(path);
    throw Failure("no reader for " + kind);
}

static void check(const Raw& raw) {
    if (raw.nodes.size() > MOST_NODES) throw Failure("more than 100000 nodes");
    if (raw.pictures.size() > MOST_PICTURES) throw Failure("more than 512 pictures");
    uint64_t corners = 0, triangles = 0;
    for (const Part& part : raw.parts) {
        corners += part.corners.size();
        triangles += part.indices.size() / 3;
        for (uint32_t index : part.indices) if (index >= part.corners.size()) throw Failure("a triangle names a corner that is not there");
    }
    if (corners > MOST_CORNERS) throw Failure("more than 20 million corners");
    if (triangles == 0) throw Failure("no triangles in it");
}

static void fit_pictures(Raw& raw, uint32_t most) {
    std::vector<bool> light(raw.pictures.size(), false);
    for (const Material& material : raw.materials) {
        for (const Layer& layer : material.layers) {
            if (layer.picture >= 0 && (layer.slot == Slot::Colour || layer.slot == Slot::Glow)) light[size_t(layer.picture)] = true;
        }
    }
    for (size_t i = 0; i < raw.pictures.size(); i++) fit_picture(raw.pictures[i], most, light[i]);
}

static uint32_t side_of(const char* text) { return uint32_t(std::clamp(std::atoi(text), 4, int(MOST_SIDE))); }

int main(int count, char** words) {
    limit_myself();
    const std::string task = count > 3 ? words[1] : "";
    try {
        const fs::path from = count > 3 ? fs::u8path(words[2]) : "", to = count > 3 ? fs::u8path(words[3]) : "";
        if (task == "model" && count == 6) {
            Raw raw = read_model(from, Folder{fs::u8path(words[5])});
            check(raw);
            fit_pictures(raw, side_of(words[4]));
            write_raw(raw, to);
        } else if (task == "picture" && count == 5) {
            Raw raw;
            raw.pictures.push_back(read_picture(read_file(from), from.stem().u8string()));
            fit_picture(raw.pictures[0], side_of(words[4]), true);
            write_raw(raw, to);
        } else if (task == "sound") {
            read_sound(from, to);
        } else if (task == "font") {
            read_font(from, to);
        } else if (task == "unpack") {
            unpack(from, to);
        } else {
            std::fputs(USAGE, stderr);
            return 2;
        }
        return 0;
    } catch (const std::bad_alloc&) {
        std::cerr << "it needs more memory than a file may have\n";
    } catch (const std::exception& wrong) {
        std::cerr << wrong.what() << "\n";
    }
    return 1;
}
