#include "raw.hpp"

namespace fs = std::filesystem;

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

void read_task(const std::string& task, const fs::path& from, const fs::path& to, uint32_t most, const fs::path& folder) {
    if (task == "model") {
        Raw raw = read_model(from, Folder{folder});
        check(raw);
        fit_pictures(raw, most);
        write_raw(raw, to);
    } else if (task == "picture") {
        Raw raw;
        raw.pictures.push_back(read_picture(read_file(from), from.stem().u8string()));
        fit_picture(raw.pictures[0], most, true);
        write_raw(raw, to);
    } else if (task == "light") {
        write_file(to, write_light(read_picture(read_file(from), ""), most));
    } else if (task == "sound") {
        read_sound(from, to);
    } else if (task == "font") {
        read_font(from, to);
    } else {
        unpack(from, to);
    }
}
