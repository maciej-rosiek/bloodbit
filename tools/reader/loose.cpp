#include "raw.hpp"

#include <tinyply.h>

#include <algorithm>
#include <cmath>
#include <cstring>
#include <sstream>

namespace fs = std::filesystem;

static Raw one_part(Part part, const fs::path& path) {
    Raw raw;
    raw.unit_known = false;
    part.name = path.stem().u8string();
    Node node;
    node.name = part.name;
    node.parts.push_back(0);
    raw.parts.push_back(std::move(part));
    raw.nodes.push_back(std::move(node));
    return raw;
}

/// The files of printers have z up.
static void stand_up(float (&place)[3]) {
    const float y = place[1];
    place[1] = place[2];
    place[2] = -y;
}

Raw read_stl(const fs::path& path) {
    const Bytes bytes = read_file(path);
    Part part;
    uint32_t count = 0;
    if (bytes.size() >= 84) std::memcpy(&count, &bytes[80], 4);
    if (count > 0 && bytes.size() >= 84 + uint64_t(count) * 50) {
        if (count > MOST_CORNERS / 3) throw Failure("more than 20 million corners");
        for (uint32_t i = 0; i < count; i++) {
            float numbers[12];
            std::memcpy(numbers, &bytes[84 + size_t(i) * 50], 48);
            for (int k = 1; k < 4; k++) {
                Corner corner;
                std::copy_n(&numbers[k * 3], 3, corner.place);
                part.corners.push_back(corner);
            }
        }
    } else {
        std::istringstream text(std::string(bytes.begin(), bytes.end()));
        std::string word;
        if (!(text >> word) || lower(word) != "solid") throw Failure("this is no STL file, or it is cut off");
        while (text >> word) {
            if (lower(word) != "vertex") continue;
            Corner corner;
            if (!(text >> corner.place[0] >> corner.place[1] >> corner.place[2])) throw Failure("a corner in this STL file is no number");
            part.corners.push_back(corner);
            if (part.corners.size() > MOST_CORNERS) throw Failure("more than 20 million corners");
        }
        part.corners.resize(part.corners.size() / 3 * 3);
    }
    for (Corner& corner : part.corners) {
        for (float value : corner.place) if (!std::isfinite(value)) throw Failure("a corner is no number");
        stand_up(corner.place);
        part.indices.push_back(uint32_t(part.indices.size()));
    }
    return one_part(std::move(part), path);
}

static std::vector<float> numbers_of(const tinyply::PlyData& data) {
    const size_t size = size_t(tinyply::PropertyTable[data.t].stride), count = data.buffer.size_bytes() / size;
    std::vector<float> list(count);
    const uint8_t* from = data.buffer.get_const();
    for (size_t i = 0; i < count; i++, from += size) {
        const auto as = [&](auto kind) { std::memcpy(&kind, from, sizeof kind); return kind; };
        switch (data.t) {
            case tinyply::Type::FLOAT32: list[i] = as(float()); break;
            case tinyply::Type::FLOAT64: list[i] = float(as(double())); break;
            case tinyply::Type::UINT8: list[i] = float(as(uint8_t())) / 255; break;
            case tinyply::Type::UINT16: list[i] = float(as(uint16_t())) / 65535; break;
            default: throw Failure("this PLY file has a kind of number without a reader");
        }
    }
    return list;
}

Raw read_ply(const fs::path& path) {
    const Bytes bytes = read_file(path);
    std::istringstream stream(std::string(bytes.begin(), bytes.end()), std::ios::binary);
    tinyply::PlyFile file;
    std::shared_ptr<tinyply::PlyData> places, normals, colours, uvs, faces;
    try {
        if (!file.parse_header(stream)) throw Failure("this is no PLY file");
        for (const auto& element : file.get_elements()) if (element.size > MOST_CORNERS) throw Failure("more than 20 million corners");
        const auto wish = [&](const std::string& element, const std::vector<std::string>& names, uint32_t length) -> std::shared_ptr<tinyply::PlyData> {
            try { return file.request_properties_from_element(element, names, length); } catch (const std::exception&) { return nullptr; }
        };
        places = wish("vertex", {"x", "y", "z"}, 0);
        normals = wish("vertex", {"nx", "ny", "nz"}, 0);
        colours = wish("vertex", {"red", "green", "blue"}, 0);
        for (const auto& names : {std::pair{"s", "t"}, std::pair{"u", "v"}, std::pair{"texture_u", "texture_v"}}) if (!uvs) uvs = wish("vertex", {names.first, names.second}, 0);
        for (const char* name : {"vertex_indices", "vertex_index"}) if (!faces) faces = wish("face", {name}, 0);
        if (!places) throw Failure("it has no corners");
        if (!faces) throw Failure("it has points and no triangles");
        file.read(stream);
    } catch (const Failure&) {
        throw;
    } catch (const std::exception&) {
        throw Failure("this PLY file is broken");
    }
    Part part;
    const std::vector<float> place = numbers_of(*places);
    const std::vector<float> normal = normals ? numbers_of(*normals) : std::vector<float>(), colour = colours ? numbers_of(*colours) : std::vector<float>(), uv = uvs ? numbers_of(*uvs) : std::vector<float>();
    part.corners.resize(place.size() / 3);
    part.normals = normal.size() == place.size();
    part.colours = colour.size() == place.size();
    part.uvs = uv.size() == part.corners.size() * 2;
    for (size_t i = 0; i < part.corners.size(); i++) {
        Corner& corner = part.corners[i];
        std::copy_n(&place[i * 3], 3, corner.place);
        stand_up(corner.place);
        if (part.normals) { std::copy_n(&normal[i * 3], 3, corner.normal); stand_up(corner.normal); }
        if (part.colours) for (int k = 0; k < 3; k++) corner.colour[k] = std::pow(colour[i * 3 + size_t(k)], 2.2f);
        if (part.uvs) { corner.uv[0] = uv[i * 2]; corner.uv[1] = 1 - uv[i * 2 + 1]; }
    }
    const size_t size = size_t(tinyply::PropertyTable[faces->t].stride), count = faces->buffer.size_bytes() / size;
    if (size != 4 && size != 2 && size != 1) throw Failure("this PLY file has a kind of number without a reader");
    std::vector<uint32_t> given(count);
    for (size_t i = 0; i < count; i++) std::memcpy(&given[i], faces->buffer.get_const() + i * size, size);
    size_t at = 0;
    for (size_t face = 0; face < faces->count; face++) {
        const size_t sides = faces->list_sizes.empty() ? count / std::max<size_t>(faces->count, 1) : faces->list_sizes[face];
        if (sides > count - at) throw Failure("this PLY file is cut off");
        for (size_t k = 2; k < sides; k++) part.indices.insert(part.indices.end(), {given[at], given[at + k - 1], given[at + k]});
        at += sides;
    }
    return one_part(std::move(part), path);
}
