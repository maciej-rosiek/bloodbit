#include "raw.hpp"

#define CGLTF_IMPLEMENTATION
#include <cgltf.h>
#include <draco/compression/decode.h>
#include <meshoptimizer.h>

#include <algorithm>
#include <cmath>
#include <cstring>
#include <memory>
#include <set>

namespace fs = std::filesystem;

namespace {
struct Source {
    fs::path beside;
    const Folder& folder;
};

const std::set<std::string> KNOWN = {
    "KHR_texture_transform", "KHR_materials_unlit", "KHR_materials_emissive_strength", "KHR_materials_pbrSpecularGlossiness", "KHR_draco_mesh_compression",
    "EXT_meshopt_compression", "KHR_meshopt_compression", "KHR_mesh_quantization", "KHR_texture_basisu", "EXT_texture_webp"};

cgltf_result read_beside(const cgltf_memory_options*, const cgltf_file_options* options, const char* path, cgltf_size* size, void** data) {
    const auto& source = *static_cast<const Source*>(options->user_data);
    try {
        const fs::path name = fs::u8path(path).lexically_relative(source.beside);
        const fs::path found = source.folder.find(source.beside, name.generic_u8string());
        if (found.empty()) return cgltf_result_file_not_found;
        const Bytes bytes = read_file(found);
        if (*size > bytes.size()) return cgltf_result_data_too_short;
        *data = std::malloc(std::max<size_t>(bytes.size(), 1));
        if (!*data) return cgltf_result_out_of_memory;
        std::memcpy(*data, bytes.data(), bytes.size());
        *size = bytes.size();
        return cgltf_result_success;
    } catch (const std::exception&) {
        return cgltf_result_io_error;
    }
}

void release(const cgltf_memory_options*, const cgltf_file_options*, void* data) { std::free(data); }

std::string named(const char* name, const std::string& other) { return name && *name ? name : other; }

const uint8_t* bytes_of(const cgltf_buffer_view& view) { return cgltf_buffer_view_data(&view); }

void unpack_meshopt(cgltf_data& data) {
    for (cgltf_size i = 0; i < data.buffer_views_count; i++) {
        cgltf_buffer_view& view = data.buffer_views[i];
        if (!view.has_meshopt_compression) continue;
        const cgltf_meshopt_compression& packed = view.meshopt_compression;
        if (!packed.buffer || !packed.buffer->data || packed.offset > packed.buffer->size || packed.size > packed.buffer->size - packed.offset) throw Failure("a packed buffer is too short");
        if (packed.stride == 0 || packed.count > MOST_BYTES / packed.stride || packed.count * packed.stride < view.size) throw Failure("a packed buffer has a wrong size");
        const auto* from = static_cast<const uint8_t*>(packed.buffer->data) + packed.offset;
        void* to = std::malloc(std::max<size_t>(packed.count * packed.stride, 1));
        if (!to) throw std::bad_alloc();
        view.data = to;
        int wrong = 0;
        switch (packed.mode) {
            case cgltf_meshopt_compression_mode_attributes: wrong = meshopt_decodeVertexBuffer(to, packed.count, packed.stride, from, packed.size); break;
            case cgltf_meshopt_compression_mode_triangles: wrong = meshopt_decodeIndexBuffer(to, packed.count, packed.stride, from, packed.size); break;
            case cgltf_meshopt_compression_mode_indices: wrong = meshopt_decodeIndexSequence(to, packed.count, packed.stride, from, packed.size); break;
            default: wrong = 1;
        }
        if (wrong) throw Failure("a packed buffer is broken");
        switch (packed.filter) {
            case cgltf_meshopt_compression_filter_octahedral: meshopt_decodeFilterOct(to, packed.count, packed.stride); break;
            case cgltf_meshopt_compression_filter_quaternion: meshopt_decodeFilterQuat(to, packed.count, packed.stride); break;
            case cgltf_meshopt_compression_filter_exponential: meshopt_decodeFilterExp(to, packed.count, packed.stride); break;
            default: break;
        }
    }
}

struct Reading {
    const cgltf_data& data;
    Raw& raw;
    std::map<const cgltf_primitive*, int> parts;
    std::map<std::pair<const cgltf_image*, int>, int> pictures;
    const Source& source;

    int picture(const cgltf_image* image);
    void layer(Material& to, Slot slot, const cgltf_texture_view& view, int channel, bool inverted);
    void materials();
    void part(const cgltf_mesh& mesh, const cgltf_primitive& primitive);
    void shapes(const cgltf_mesh& mesh, const cgltf_primitive& primitive, Part& to);
    void nodes();
    void skins();
    void clips();
};

int Reading::picture(const cgltf_image* image) {
    if (!image) return -1;
    const auto old = pictures.find({image, 0});
    if (old != pictures.end()) return old->second;
    const std::string name = named(image->name, image->uri && std::strncmp(image->uri, "data:", 5) != 0 ? fs::u8path(image->uri).stem().u8string() : "picture " + std::to_string(raw.pictures.size() + 1));
    int index = -1;
    try {
        Bytes bytes;
        if (image->buffer_view) {
            const uint8_t* from = bytes_of(*image->buffer_view);
            if (!from) throw Failure("its bytes are missing");
            bytes.assign(from, from + image->buffer_view->size);
        } else if (image->uri && std::strncmp(image->uri, "data:", 5) == 0) {
            const char* comma = std::strchr(image->uri, ',');
            if (!comma || comma - image->uri < 7 || std::strncmp(comma - 7, ";base64", 7) != 0) throw Failure("it is not base64");
            size_t length = std::strlen(comma + 1);
            while (length > 0 && comma[length] == '=') length--;
            const size_t size = length / 4 * 3 + (length % 4 == 3 ? 2 : length % 4 == 2 ? 1 : 0);
            void* to = nullptr;
            const cgltf_options options{};
            if (cgltf_load_buffer_base64(&options, size, comma + 1, &to) != cgltf_result_success) throw Failure("its base64 is broken");
            bytes.assign(static_cast<uint8_t*>(to), static_cast<uint8_t*>(to) + size);
            std::free(to);
        } else if (image->uri) {
            std::string uri = image->uri;
            uri.resize(cgltf_decode_uri(uri.data()));
            const fs::path found = source.folder.find(source.beside, uri);
            if (found.empty()) throw Failure("the file is not there");
            bytes = read_file(found);
        } else {
            throw Failure("it has no bytes");
        }
        Picture made = read_picture(bytes, name);
        raw.pictures.push_back(std::move(made));
        index = int(raw.pictures.size()) - 1;
    } catch (const Failure& wrong) {
        raw.note("left out the picture \"" + name + "\": " + wrong.what());
    }
    pictures[{image, 0}] = index;
    return index;
}

void Reading::layer(Material& to, Slot slot, const cgltf_texture_view& view, int channel, bool inverted) {
    if (!view.texture) return;
    const cgltf_texture& texture = *view.texture;
    int found = -1;
    for (const cgltf_image* image : {texture.basisu_image, texture.webp_image, texture.image}) {
        if (image && found < 0) found = picture(image);
    }
    if (found < 0) return;
    Layer layer{slot, found, channel, inverted, view.texcoord};
    if (view.has_transform) {
        std::copy_n(view.transform.offset, 2, layer.offset);
        std::copy_n(view.transform.scale, 2, layer.scale);
        layer.turn = view.transform.rotation;
        if (view.transform.has_texcoord) layer.uv = view.transform.texcoord;
    }
    if (texture.sampler) {
        if (texture.sampler->mag_filter == cgltf_filter_type_nearest) to.sharp = true;
        if (texture.sampler->wrap_s != cgltf_wrap_mode_repeat || texture.sampler->wrap_t != cgltf_wrap_mode_repeat) raw.note("pictures that end at their edge repeat now");
    }
    to.layers.push_back(layer);
}

void Reading::materials() {
    for (cgltf_size i = 0; i < data.materials_count; i++) {
        const cgltf_material& from = data.materials[i];
        Material to;
        to.name = named(from.name, "material " + std::to_string(i + 1));
        if (from.has_pbr_specular_glossiness && !from.has_pbr_metallic_roughness) {
            const auto& old = from.pbr_specular_glossiness;
            std::copy_n(old.diffuse_factor, 4, to.colour);
            to.roughness = 1 - old.glossiness_factor;
            layer(to, Slot::Colour, old.diffuse_texture, 0, false);
            if (old.specular_glossiness_texture.texture) {
                to.roughness = 1;
                layer(to, Slot::Roughness, old.specular_glossiness_texture, 3, true);
            }
            raw.note("the old kind of material with specular and glossiness became colour and roughness");
        } else {
            const auto& now = from.pbr_metallic_roughness;
            if (from.has_pbr_metallic_roughness) {
                std::copy_n(now.base_color_factor, 4, to.colour);
                to.roughness = now.roughness_factor;
                to.metal = now.metallic_factor;
                layer(to, Slot::Colour, now.base_color_texture, 0, false);
                layer(to, Slot::Roughness, now.metallic_roughness_texture, 1, false);
                layer(to, Slot::Metal, now.metallic_roughness_texture, 2, false);
            } else {
                to.metal = 1;
            }
        }
        layer(to, Slot::Normal, from.normal_texture, 0, false);
        layer(to, Slot::Occlusion, from.occlusion_texture, 0, false);
        layer(to, Slot::Glow, from.emissive_texture, 0, false);
        if (from.normal_texture.texture) to.normal_depth = from.normal_texture.scale;
        std::copy_n(from.emissive_factor, 3, to.emission);
        if (from.has_emissive_strength) to.energy = from.emissive_strength.emissive_strength;
        to.clear = from.alpha_mode == cgltf_alpha_mode_blend;
        if (from.alpha_mode == cgltf_alpha_mode_mask) to.cutoff = from.alpha_cutoff;
        if (from.has_transmission && from.transmission.transmission_factor > 0) {
            to.clear = true;
            to.colour[3] = std::min(to.colour[3], 1 - 0.75f * from.transmission.transmission_factor);
            raw.note("glass became a clear material");
        }
        to.both_sides = from.double_sided;
        to.unlit = from.unlit;
        raw.materials.push_back(std::move(to));
    }
}

void check_accessor(const cgltf_accessor& accessor, size_t corners) {
    if (accessor.count != corners) throw Failure("the lists of corners have different lengths");
}

void unpack_draco(const cgltf_data& data, const cgltf_primitive& from, Part& to, std::map<const cgltf_attribute*, std::vector<float>>& values) {
    const cgltf_draco_mesh_compression& packed = from.draco_mesh_compression;
    if (!packed.buffer_view || !bytes_of(*packed.buffer_view)) throw Failure("a packed mesh has no bytes");
    draco::DecoderBuffer buffer;
    buffer.Init(reinterpret_cast<const char*>(bytes_of(*packed.buffer_view)), packed.buffer_view->size);
    draco::Decoder decoder;
    auto made = decoder.DecodeMeshFromBuffer(&buffer);
    if (!made.ok()) throw Failure("a mesh packed with Draco is broken");
    const std::unique_ptr<draco::Mesh> mesh = std::move(made).value();
    if (mesh->num_points() > MOST_CORNERS || mesh->num_faces() > MOST_CORNERS) throw Failure("more than 20 million corners");
    to.corners.resize(mesh->num_points());
    for (draco::FaceIndex face(0); face < mesh->num_faces(); ++face) {
        for (int k = 0; k < 3; k++) to.indices.push_back(mesh->face(face)[size_t(k)].value());
    }
    for (cgltf_size a = 0; a < from.attributes_count; a++) {
        const cgltf_attribute& wanted = from.attributes[a];
        for (cgltf_size k = 0; k < packed.attributes_count; k++) {
            if (!packed.attributes[k].name || !wanted.name || std::strcmp(packed.attributes[k].name, wanted.name) != 0) continue;
            const draco::PointAttribute* attribute = mesh->GetAttributeByUniqueId(uint32_t(cgltf_accessor_index(&data, packed.attributes[k].data)));
            if (!attribute) continue;
            const size_t wide = cgltf_num_components(wanted.data->type);
            std::vector<float>& list = values[&wanted];
            list.assign(size_t(mesh->num_points()) * wide, 0);
            for (draco::PointIndex point(0); point < mesh->num_points(); ++point) {
                float one[16]{};
                attribute->ConvertValue<float>(attribute->mapped_index(point), int8_t(std::min<size_t>(wide, 16)), one);
                std::copy_n(one, wide, list.begin() + std::ptrdiff_t(point.value() * wide));
            }
        }
    }
}

void Reading::part(const cgltf_mesh& mesh, const cgltf_primitive& primitive) {
    if (parts.count(&primitive)) return;
    parts[&primitive] = -1;
    if (primitive.type != cgltf_primitive_type_triangles && primitive.type != cgltf_primitive_type_triangle_strip && primitive.type != cgltf_primitive_type_triangle_fan) {
        raw.note("left out points and lines");
        return;
    }
    Part to;
    to.name = named(mesh.name, "mesh " + std::to_string(cgltf_mesh_index(&data, &mesh) + 1));
    if (mesh.primitives_count > 1) to.name += " " + std::to_string(&primitive - mesh.primitives + 1);
    if (primitive.material) to.material = int(cgltf_material_index(&data, primitive.material));
    std::map<const cgltf_attribute*, std::vector<float>> unpacked;
    if (primitive.has_draco_mesh_compression) unpack_draco(data, primitive, to, unpacked);
    size_t corners = to.corners.size();
    for (cgltf_size a = 0; a < primitive.attributes_count && corners == 0; a++) if (primitive.attributes[a].type == cgltf_attribute_type_position) corners = primitive.attributes[a].data->count;
    if (corners == 0) return;
    if (corners > MOST_CORNERS) throw Failure("more than 20 million corners");
    to.corners.resize(corners);
    for (cgltf_size a = 0; a < primitive.attributes_count; a++) {
        const cgltf_attribute& attribute = primitive.attributes[a];
        const size_t wide = cgltf_num_components(attribute.data->type);
        std::vector<float> values;
        if (unpacked.count(&attribute)) {
            values = std::move(unpacked[&attribute]);
        } else {
            check_accessor(*attribute.data, corners);
            values.resize(corners * wide);
            if (cgltf_accessor_unpack_floats(attribute.data, values.data(), values.size()) != values.size()) throw Failure("a list of corners has no bytes");
        }
        const auto put = [&](size_t many, auto place) {
            for (size_t i = 0; i < corners; i++) std::copy_n(&values[i * wide], std::min(wide, many), place(to.corners[i]));
        };
        switch (attribute.type) {
            case cgltf_attribute_type_position: put(3, [](Corner& c) { return c.place; }); break;
            case cgltf_attribute_type_normal: put(3, [](Corner& c) { return c.normal; }); to.normals = true; break;
            case cgltf_attribute_type_texcoord:
                if (attribute.index == 0) { put(2, [](Corner& c) { return c.uv; }); to.uvs = true; }
                if (attribute.index == 1) put(2, [](Corner& c) { return c.uv2; });
                break;
            case cgltf_attribute_type_color: if (attribute.index == 0) { put(4, [](Corner& c) { return c.colour; }); to.colours = true; } break;
            case cgltf_attribute_type_joints:
                if (attribute.index == 0) { put(4, [](Corner& c) { return c.joints; }); to.skinned = true; } else raw.note("only the first 4 bones move a corner");
                break;
            case cgltf_attribute_type_weights: if (attribute.index == 0) put(4, [](Corner& c) { return c.weights; }); break;
            default: break;
        }
    }
    if (!primitive.has_draco_mesh_compression) {
        std::vector<uint32_t> given;
        if (primitive.indices) {
            if (primitive.indices->count > MOST_CORNERS * 6) throw Failure("too many triangles");
            given.resize(primitive.indices->count);
            if (cgltf_accessor_unpack_indices(primitive.indices, given.data(), 4, given.size()) != given.size()) {
                for (size_t i = 0; i < given.size(); i++) given[i] = uint32_t(cgltf_accessor_read_index(primitive.indices, i));
            }
        } else {
            given.resize(corners);
            for (size_t i = 0; i < corners; i++) given[i] = uint32_t(i);
        }
        if (primitive.type == cgltf_primitive_type_triangles) {
            given.resize(given.size() / 3 * 3);
            to.indices = std::move(given);
        } else {
            for (size_t i = 2; i < given.size(); i++) {
                const bool fan = primitive.type == cgltf_primitive_type_triangle_fan;
                const uint32_t a = fan ? given[0] : given[i - 2], b = given[i - 1], c = given[i];
                if (!fan && i % 2 == 1) to.indices.insert(to.indices.end(), {b, a, c});
                else to.indices.insert(to.indices.end(), {a, b, c});
            }
        }
    }
    if (primitive.targets_count > 0) shapes(mesh, primitive, to);
    raw.parts.push_back(std::move(to));
    parts[&primitive] = int(raw.parts.size()) - 1;
}

void Reading::shapes(const cgltf_mesh& mesh, const cgltf_primitive& primitive, Part& to) {
    const size_t corners = to.corners.size(), count = primitive.targets_count;
    if (count > MOST_SHAPES || count * corners * 6 > MOST_MOVES) { raw.note("left out the shapes of a mesh: there are too many"); return; }
    if (primitive.has_draco_mesh_compression) { raw.note("left out the shapes of a mesh that Draco packed"); return; }
    std::vector<float> whole(count * corners * 6, 0.0f);
    std::vector<std::string> names;
    for (size_t s = 0; s < count; s++) {
        names.push_back(named(s < mesh.target_names_count ? mesh.target_names[s] : nullptr, "shape " + std::to_string(s + 1)));
        const cgltf_morph_target& target = primitive.targets[s];
        for (cgltf_size a = 0; a < target.attributes_count; a++) {
            const cgltf_attribute& attribute = target.attributes[a];
            const size_t first = attribute.type == cgltf_attribute_type_position ? 0 : 3;
            if (attribute.type != cgltf_attribute_type_position && attribute.type != cgltf_attribute_type_normal) continue;
            check_accessor(*attribute.data, corners);
            if (cgltf_num_components(attribute.data->type) != 3) throw Failure("a shape has lists that do not fit");
            std::vector<float> values(corners * 3);
            if (cgltf_accessor_unpack_floats(attribute.data, values.data(), values.size()) != values.size()) throw Failure("a shape has no bytes");
            for (size_t i = 0; i < corners; i++) std::copy_n(&values[i * 3], 3, &whole[(s * corners + i) * 6 + first]);
        }
    }
    to.shape(names, whole);
}

void split(const float* m, Node& to) {
    float size[3];
    for (int k = 0; k < 3; k++) size[k] = std::sqrt(m[k * 4] * m[k * 4] + m[k * 4 + 1] * m[k * 4 + 1] + m[k * 4 + 2] * m[k * 4 + 2]);
    const float turned = m[0] * (m[5] * m[10] - m[6] * m[9]) - m[4] * (m[1] * m[10] - m[2] * m[9]) + m[8] * (m[1] * m[6] - m[2] * m[5]);
    if (turned < 0) size[0] = -size[0];
    float r[3][3];
    for (int k = 0; k < 3; k++) for (int j = 0; j < 3; j++) r[j][k] = size[k] == 0 ? float(j == k) : m[k * 4 + j] / size[k];
    const float trace = r[0][0] + r[1][1] + r[2][2];
    float q[4];
    if (trace > 0) {
        const float s = std::sqrt(trace + 1) * 2;
        q[3] = s / 4; q[0] = (r[2][1] - r[1][2]) / s; q[1] = (r[0][2] - r[2][0]) / s; q[2] = (r[1][0] - r[0][1]) / s;
    } else {
        const int i = r[0][0] > r[1][1] ? (r[0][0] > r[2][2] ? 0 : 2) : (r[1][1] > r[2][2] ? 1 : 2), j = (i + 1) % 3, k = (i + 2) % 3;
        const float s = std::sqrt(std::max(r[i][i] - r[j][j] - r[k][k] + 1, 1e-12f)) * 2;
        q[i] = s / 4; q[3] = (r[k][j] - r[j][k]) / s; q[j] = (r[j][i] + r[i][j]) / s; q[k] = (r[k][i] + r[i][k]) / s;
    }
    std::copy_n(q, 4, to.turn);
    std::copy_n(size, 3, to.size);
    std::copy_n(m + 12, 3, to.place);
}

void Reading::nodes() {
    const cgltf_scene* scene = data.scene ? data.scene : data.scenes_count > 0 ? &data.scenes[0] : nullptr;
    if (data.scenes_count > 1) raw.note("took only the first of " + std::to_string(data.scenes_count) + " scenes");
    std::set<const cgltf_node*> wanted;
    std::vector<const cgltf_node*> open;
    if (scene) open.assign(scene->nodes, scene->nodes + scene->nodes_count);
    else for (cgltf_size i = 0; i < data.nodes_count; i++) if (!data.nodes[i].parent) open.push_back(&data.nodes[i]);
    while (!open.empty()) {
        const cgltf_node* one = open.back();
        open.pop_back();
        if (!wanted.insert(one).second) continue;
        open.insert(open.end(), one->children, one->children + one->children_count);
    }
    for (cgltf_size i = 0; i < data.nodes_count; i++) {
        const cgltf_node& from = data.nodes[i];
        Node to;
        to.name = named(from.name, "");
        if (from.parent) to.parent = int(cgltf_node_index(&data, from.parent));
        if (from.has_matrix) {
            split(from.matrix, to);
        } else {
            if (from.has_translation) std::copy_n(from.translation, 3, to.place);
            if (from.has_rotation) std::copy_n(from.rotation, 4, to.turn);
            if (from.has_scale) std::copy_n(from.scale, 3, to.size);
        }
        if (from.skin) to.skin = int(cgltf_skin_index(&data, from.skin));
        if (from.camera) raw.note("left out cameras");
        if (from.light) raw.note("left out lights");
        if (from.has_mesh_gpu_instancing) raw.note("left out copies made by EXT_mesh_gpu_instancing");
        if (from.mesh && wanted.count(&from)) {
            for (cgltf_size k = 0; k < from.mesh->primitives_count; k++) {
                part(*from.mesh, from.mesh->primitives[k]);
                const int made = parts[&from.mesh->primitives[k]];
                if (made >= 0) to.parts.push_back(made);
            }
        }
        raw.nodes.push_back(std::move(to));
    }
}

void Reading::skins() {
    for (cgltf_size i = 0; i < data.skins_count; i++) {
        const cgltf_skin& from = data.skins[i];
        Skin to;
        for (cgltf_size k = 0; k < from.joints_count; k++) {
            to.joints.push_back(int(cgltf_node_index(&data, from.joints[k])));
            float m[16]{1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1};
            if (from.inverse_bind_matrices && !cgltf_accessor_read_float(from.inverse_bind_matrices, k, m, 16)) throw Failure("a skin has no places for its bones");
            for (int row = 0; row < 3; row++) for (int column = 0; column < 4; column++) to.inverse.push_back(m[column * 4 + row]);
        }
        raw.skins.push_back(std::move(to));
    }
}

void Reading::clips() {
    uint64_t keys = 0;
    for (cgltf_size i = 0; i < data.animations_count; i++) {
        const cgltf_animation& from = data.animations[i];
        Clip to;
        to.name = named(from.name, "clip " + std::to_string(i + 1));
        for (cgltf_size k = 0; k < from.channels_count; k++) {
            const cgltf_animation_channel& channel = from.channels[k];
            if (!channel.target_node || !channel.sampler) continue;
            Track track;
            track.node = int(cgltf_node_index(&data, channel.target_node));
            switch (channel.target_path) {
                case cgltf_animation_path_type_translation: track.path = Path::Place; break;
                case cgltf_animation_path_type_rotation: track.path = Path::Turn; break;
                case cgltf_animation_path_type_scale: track.path = Path::Size; break;
                case cgltf_animation_path_type_weights: track.path = Path::Shape; break;
                default: continue;
            }
            const cgltf_animation_sampler& sampler = *channel.sampler;
            const cgltf_mesh* mesh = channel.target_node->mesh;
            const size_t shapes = track.path == Path::Shape && mesh && mesh->primitives_count > 0 ? mesh->primitives[0].targets_count : 0;
            if (track.path == Path::Shape && (shapes == 0 || shapes > MOST_SHAPES)) continue;
            const size_t wide = track.path == Path::Shape ? shapes : track.path == Path::Turn ? 4 : 3, count = sampler.input->count;
            const bool curved = sampler.interpolation == cgltf_interpolation_type_cubic_spline;
            if (count == 0) continue;
            keys += count * (shapes ? shapes : 1);
            if (keys > MOST_KEYS || sampler.output->count != count * (curved ? 3 : 1) * (shapes ? shapes : 1) || cgltf_num_components(sampler.output->type) != (shapes ? 1 : wide)) throw Failure("an animation has lists that do not fit");
            std::vector<float> times(count), values(count * wide * (curved ? 3 : 1));
            if (cgltf_accessor_unpack_floats(sampler.input, times.data(), count) != count || cgltf_accessor_unpack_floats(sampler.output, values.data(), values.size()) != values.size()) throw Failure("an animation has no bytes");
            track.steps = sampler.interpolation == cgltf_interpolation_type_step;
            if (!curved) {
                track.times = std::move(times);
                track.values = std::move(values);
            } else {
                for (size_t at = 0; at < count; at++) {
                    const float start = times[at], span = at + 1 < count ? times[at + 1] - start : 0;
                    const int pieces = at + 1 < count ? std::clamp(int(std::ceil(span * 30)), 1, 1000) : 1;
                    for (int piece = 0; piece < pieces; piece++) {
                        const float t = float(piece) / float(pieces), t2 = t * t, t3 = t2 * t;
                        track.times.push_back(start + span * t);
                        for (size_t c = 0; c < wide; c++) {
                            const float* here = &values[(at * 3 + 1) * wide];
                            if (piece == 0) { track.values.push_back(here[c]); continue; }
                            const float* next = here + 3 * wide;
                            track.values.push_back((2 * t3 - 3 * t2 + 1) * here[c] + (t3 - 2 * t2 + t) * span * here[wide + c] + (3 * t2 - 2 * t3) * next[c] + (t3 - t2) * span * next[c - wide]);
                        }
                    }
                }
            }
            to.length = std::max(to.length, track.times.back());
            for (size_t s = 0; s < shapes; s++) {
                Track one{track.node, track.path, int(s), track.steps, track.times, {}};
                for (size_t at = 0; at < track.times.size(); at++) one.values.push_back(track.values[at * shapes + s]);
                to.tracks.push_back(std::move(one));
            }
            if (shapes == 0) to.tracks.push_back(std::move(track));
        }
        if (!to.tracks.empty()) raw.clips.push_back(std::move(to));
    }
}

void read_facts(const cgltf_data& data, Raw& raw) {
    if (data.asset.generator) raw.facts["made with"] = data.asset.generator;
    if (data.asset.copyright) raw.facts["copyright"] = data.asset.copyright;
    const std::string extras = data.asset.extras.data ? data.asset.extras.data : "";
    for (const std::string key : {"author", "license", "source", "title"}) {
        const size_t at = extras.find("\"" + key + "\"");
        if (at == std::string::npos) continue;
        const size_t first = extras.find('"', extras.find(':', at));
        if (first == std::string::npos) continue;
        std::string value;
        for (size_t i = first + 1; i < extras.size() && extras[i] != '"' && value.size() < 500; i++) value += extras[i] == '\\' && i + 1 < extras.size() ? extras[++i] : extras[i];
        raw.facts[key] = value;
    }
}
}

Raw read_gltf(const fs::path& path, const Folder& folder) {
    const Source source{fs::weakly_canonical(path).parent_path(), folder};
    const Bytes bytes = read_file(path);
    cgltf_options options{};
    options.file.read = read_beside;
    options.file.release = release;
    options.file.user_data = const_cast<Source*>(&source);
    cgltf_data* parsed = nullptr;
    if (cgltf_parse(&options, bytes.data(), bytes.size(), &parsed) != cgltf_result_success) throw Failure("this is no glTF file, or it is broken");
    const std::unique_ptr<cgltf_data, decltype(&cgltf_free)> data(parsed, cgltf_free);
    if (data->nodes_count > MOST_NODES) throw Failure("more than 100000 nodes");
    const cgltf_result loaded = cgltf_load_buffers(&options, data.get(), (source.beside / "x").u8string().c_str());
    if (loaded == cgltf_result_file_not_found) throw Failure("the .bin file that belongs to it is missing");
    if (loaded != cgltf_result_success) throw Failure("its buffers cannot be read");
    if (cgltf_validate(data.get()) != cgltf_result_success) throw Failure("it breaks the rules of glTF");
    unpack_meshopt(*data);

    Raw raw;
    read_facts(*data, raw);
    for (cgltf_size i = 0; i < data->extensions_used_count; i++) {
        const std::string name = data->extensions_used[i];
        if (!KNOWN.count(name) && name != "KHR_materials_transmission" && name != "KHR_lights_punctual") raw.note("left out what " + name + " adds");
    }
    Reading reading{*data, raw, {}, {}, source};
    reading.materials();
    reading.nodes();
    reading.skins();
    reading.clips();
    return raw;
}
