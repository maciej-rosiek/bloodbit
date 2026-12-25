#pragma once
#include <cstdint>
#include <filesystem>
#include <map>
#include <stdexcept>
#include <string>
#include <vector>

struct Failure : std::runtime_error { using std::runtime_error::runtime_error; };

using Bytes = std::vector<uint8_t>;

constexpr uint64_t MOST_BYTES = 1ull << 30;
constexpr uint64_t MOST_CORNERS = 20'000'000;
constexpr uint64_t MOST_NODES = 100'000;
constexpr uint64_t MOST_PICTURES = 512;
constexpr uint32_t MOST_SIDE = 16384;
constexpr uint64_t MOST_KEYS = 20'000'000;
constexpr uint64_t MOST_SHAPES = 256;
constexpr uint64_t MOST_MOVES = 60'000'000;

struct Corner {
    float place[3]{}, normal[3]{}, uv[2]{}, uv2[2]{}, colour[4]{1, 1, 1, 1}, joints[4]{}, weights[4]{};
    /// Corners of one place that shapes move in different ways stay apart by this number. It is not written.
    float apart = 0;
};

/// What a mesh changes into: for each corner in `Part::moved` how its place and its normal move.
struct Shape {
    std::string name;
    std::vector<float> moves;
};

struct Part {
    std::string name;
    int material = -1;
    bool normals = false, uvs = false, colours = false, skinned = false;
    std::vector<Corner> corners;
    std::vector<uint32_t> indices;
    std::vector<uint32_t> moved;
    std::vector<Shape> shapes;

    /// `whole` holds six numbers for each corner and each shape. Only corners that move are kept.
    void shape(const std::vector<std::string>& names, const std::vector<float>& whole);
};

struct Picture {
    std::string name;
    uint32_t width = 0, height = 0, first_width = 0, first_height = 0;
    bool wide_range = false;
    /// Three numbers for each pixel when it has light of any strength; `fit_picture` leaves them alone.
    std::vector<float> light;
    Bytes pixels;
};

enum class Slot : uint32_t { Colour, Normal, Occlusion, Roughness, Metal, Glow, Opacity };

struct Layer {
    Slot slot;
    int picture = -1;
    int channel = 0;
    bool inverted = false;
    int uv = 0;
    float offset[2]{}, scale[2]{1, 1}, turn = 0;
};

struct Material {
    std::string name;
    float colour[4]{1, 1, 1, 1};
    float roughness = 1, metal = 0;
    float emission[3]{}, energy = 1;
    float normal_depth = 1, cutoff = 0;
    bool clear = false, both_sides = false, unlit = false, sharp = false;
    std::vector<Layer> layers;
};

struct Node {
    std::string name;
    int parent = -1, skin = -1;
    float place[3]{}, turn[4]{0, 0, 0, 1}, size[3]{1, 1, 1};
    std::vector<int> parts;
};

struct Skin {
    std::vector<int> joints;
    std::vector<float> inverse;
};

enum class Path : uint32_t { Place, Turn, Size, Shape };

struct Track {
    int node = 0;
    Path path = Path::Place;
    int shape = 0;
    bool steps = false;
    std::vector<float> times, values;
};

struct Clip {
    std::string name;
    float length = 0;
    std::vector<Track> tracks;
};

struct Raw {
    std::map<std::string, std::string> facts;
    std::vector<std::string> notes;
    bool unit_known = true;
    std::vector<Picture> pictures;
    std::vector<Material> materials;
    std::vector<Part> parts;
    std::vector<Node> nodes;
    std::vector<Skin> skins;
    std::vector<Clip> clips;

    void note(const std::string& text);
};

/// The files that belong to one asset. Nothing outside of `root` is read.
struct Folder {
    std::filesystem::path root;

    std::filesystem::path find(const std::filesystem::path& from, const std::string& name) const;
};

Bytes read_file(const std::filesystem::path& path);
void write_file(const std::filesystem::path& path, const Bytes& bytes);
void write_raw(const Raw& raw, const std::filesystem::path& path);
std::string lower(std::string text);

bool known_picture(const Bytes& bytes);
Picture read_picture(const Bytes& bytes, const std::string& name);
Bytes write_light(const Picture& picture, uint32_t most);
void fit_picture(Picture& picture, uint32_t most, bool light);

Raw read_gltf(const std::filesystem::path& path, const Folder& folder);
Raw read_fbx(const std::filesystem::path& path, const Folder& folder);
Raw read_stl(const std::filesystem::path& path);
Raw read_ply(const std::filesystem::path& path);
void read_sound(const std::filesystem::path& from, const std::filesystem::path& to);
void read_font(const std::filesystem::path& from, const std::filesystem::path& to);
void unpack(const std::filesystem::path& from, const std::filesystem::path& to);

/// One task of the command: `model`, `picture`, `light`, `sound`, `font` or `unpack`.
void read_task(const std::string& task, const std::filesystem::path& from, const std::filesystem::path& to, uint32_t most, const std::filesystem::path& folder);
