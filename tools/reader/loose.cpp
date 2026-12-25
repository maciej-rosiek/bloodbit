#include "raw.hpp"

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

struct Column { std::string name; size_t size; bool real, below_zero; size_t count_size; };
struct Table { std::string name; size_t rows; std::vector<Column> columns; };

/// The numbers of a PLY file one after the other, whichever way they are written.
struct Stream {
    const Bytes& bytes;
    size_t at;
    bool text, big;

    double next(const Column& column, size_t size) {
        if (text) {
            while (at < bytes.size() && bytes[at] <= ' ') at++;
            char word[64];
            size_t length = 0;
            while (at < bytes.size() && bytes[at] > ' ' && length < 63) word[length++] = char(bytes[at++]);
            word[length] = 0;
            char* end = word;
            const double value = std::strtod(word, &end);
            if (length == 0 || end != word + length) throw Failure("this PLY file is broken");
            return value;
        }
        if (size > bytes.size() - at) throw Failure("this PLY file is cut off");
        uint8_t raw[8]{};
        for (size_t i = 0; i < size; i++) raw[i] = bytes[at + (big ? size - 1 - i : i)];
        at += size;
        const auto as = [&](auto kind) { std::memcpy(&kind, raw, sizeof kind); return double(kind); };
        if (column.real) return size == 4 ? as(float()) : as(double());
        if (size == 1) return column.below_zero ? as(int8_t()) : as(uint8_t());
        if (size == 2) return column.below_zero ? as(int16_t()) : as(uint16_t());
        return column.below_zero ? as(int32_t()) : as(uint32_t());
    }
};

static Column column_of(const std::string& kind) {
    for (const auto& [words, column] : std::vector<std::pair<std::string, Column>>{{" char int8 ", {"", 1, false, true, 0}}, {" uchar uint8 ", {"", 1, false, false, 0}}, {" short int16 ", {"", 2, false, true, 0}}, {" ushort uint16 ", {"", 2, false, false, 0}},
             {" int int32 ", {"", 4, false, true, 0}}, {" uint uint32 ", {"", 4, false, false, 0}}, {" float float32 ", {"", 4, true, true, 0}}, {" double float64 ", {"", 8, true, true, 0}}}) {
        if (words.find(" " + kind + " ") != std::string::npos) return column;
    }
    throw Failure("this PLY file has a kind of number without a reader");
}

static std::vector<Table> read_head(const Bytes& bytes, Stream& stream) {
    std::vector<Table> tables;
    for (int line = 0; line < 1000; line++) {
        std::string words;
        while (stream.at < bytes.size() && bytes[stream.at] != '\n') words.push_back(char(bytes[stream.at++]));
        if (stream.at++ >= bytes.size()) break;
        std::istringstream list(words);
        std::string word, kind, name;
        list >> word >> kind >> name;
        if (line == 0 && word != "ply") break;
        if (word == "format") { stream.text = kind == "ascii"; stream.big = kind == "binary_big_endian"; }
        if (word == "element") {
            const unsigned long long rows = std::strtoull(name.c_str(), nullptr, 10);
            if (rows > MOST_CORNERS) throw Failure("more than 20 million corners");
            tables.push_back({kind, size_t(rows), {}});
        }
        if (word == "property" && !tables.empty() && tables.back().columns.size() < 256) {
            Column column = column_of(kind == "list" ? "uint8" : kind);
            if (kind == "list") {
                const Column count = column_of(name);
                if (count.real) throw Failure("this PLY file is broken");
                list >> kind >> name;
                column = column_of(kind);
                column.count_size = count.size;
            }
            column.name = name;
            tables.back().columns.push_back(column);
        }
        if (word == "end_header") return tables;
    }
    throw Failure("this is no PLY file");
}

static int place_of(const std::string& name) {
    const char* const names[] = {"x", "y", "z", "nx", "ny", "nz", "red", "green", "blue", "s", "t", "u", "v", "texture_u", "texture_v"};
    for (int i = 0; i < 15; i++) if (name == names[i]) return i < 11 ? i : 9 + (i - 9) % 2;
    return -1;
}

Raw read_ply(const fs::path& path) {
    const Bytes bytes = read_file(path);
    Stream stream{bytes, 0, false, false};
    Part part;
    bool has[11]{}, faces = false;
    for (const Table& table : read_head(bytes, stream)) {
        const bool corners = table.name == "vertex";
        if (corners) {
            for (const Column& column : table.columns) if (const int at = place_of(column.name); at >= 0 && column.count_size == 0) has[at] = true;
            if (!has[0] || !has[1] || !has[2]) throw Failure("it has no corners");
            part.normals = has[3] && has[4] && has[5];
            part.colours = has[6] && has[7] && has[8];
            part.uvs = has[9] && has[10];
        }
        for (size_t row = 0; row < table.rows && !table.columns.empty(); row++) {
            float values[11]{};
            for (const Column& column : table.columns) {
                if (column.count_size == 0) {
                    const double value = stream.next(column, column.size);
                    const int at = corners ? place_of(column.name) : -1;
                    if (at >= 0) values[at] = float(at >= 6 && at < 9 && !column.real ? value / (column.size == 1 ? 255 : 65535) : value);
                    continue;
                }
                const double count = stream.next(Column{"", column.count_size, false, false, 0}, column.count_size);
                if (count < 0 || count > double(bytes.size() - stream.at)) throw Failure("this PLY file is cut off");
                const bool sides = table.name == "face" && (column.name == "vertex_indices" || column.name == "vertex_index");
                faces = faces || sides;
                uint32_t first = 0, last = 0;
                for (size_t i = 0; i < size_t(count); i++) {
                    const double value = stream.next(column, column.size);
                    if (!sides) continue;
                    if (!(value >= 0 && value < 4294967296.0)) throw Failure("a triangle names a corner that is not there");
                    const uint32_t corner = uint32_t(value);
                    if (i >= 2) part.indices.insert(part.indices.end(), {first, last, corner});
                    if (i == 0) first = corner;
                    last = corner;
                }
            }
            if (!corners) continue;
            Corner corner;
            std::copy_n(values, 3, corner.place);
            stand_up(corner.place);
            if (part.normals) { std::copy_n(values + 3, 3, corner.normal); stand_up(corner.normal); }
            if (part.colours) for (int k = 0; k < 3; k++) corner.colour[k] = std::pow(std::max(values[6 + k], 0.0f), 2.2f);
            if (part.uvs) { corner.uv[0] = values[9]; corner.uv[1] = 1 - values[10]; }
            part.corners.push_back(corner);
        }
    }
    if (part.corners.empty()) throw Failure("it has no corners");
    if (!faces) throw Failure("it has points and no triangles");
    return one_part(std::move(part), path);
}
