#include "raw.hpp"

#include <ufbx.h>

#include <algorithm>
#include <cmath>
#include <cstring>
#include <memory>

namespace fs = std::filesystem;

namespace {
struct Source {
    fs::path beside;
    const Folder& folder;
};

std::string text_of(ufbx_string text) { return std::string(text.data, text.length); }

std::string named(ufbx_string name, const std::string& other) { return name.length > 0 ? text_of(name) : other; }

bool open_beside(void* user, ufbx_stream* stream, const char* path, size_t length, const ufbx_open_file_info*) {
    const auto& source = *static_cast<const Source*>(user);
    try {
        const std::string name(path, length);
        const fs::path relative = fs::u8path(name).lexically_relative(source.beside);
        const fs::path found = source.folder.find(source.beside, relative.empty() ? name : relative.generic_u8string());
        if (found.empty()) return false;
        const Bytes bytes = read_file(found);
        ufbx_open_memory_opts options{};
        return ufbx_open_memory(stream, bytes.data(), bytes.size(), &options, nullptr);
    } catch (const std::exception&) {
        return false;
    }
}

struct Reading {
    const ufbx_scene& scene;
    Raw& raw;
    const Source& source;
    std::map<const ufbx_texture*, int> pictures;
    std::map<const ufbx_material*, int> materials;
    std::map<const ufbx_skin_deformer*, int> skins;

    int picture(const ufbx_texture* texture);
    bool layer(Material& to, Slot slot, const ufbx_material_map& map, bool inverted);
    int material(const ufbx_material* from);
    int skin(const ufbx_skin_deformer& from);
    std::vector<int> parts(const ufbx_node& node);
    void nodes();
    void clips();
};

int Reading::picture(const ufbx_texture* texture) {
    if (texture && texture->type != UFBX_TEXTURE_FILE && texture->file_textures.count > 0) {
        raw.note("took only the first picture of a layered one");
        texture = texture->file_textures.data[0];
    }
    if (!texture) return -1;
    const auto old = pictures.find(texture);
    if (old != pictures.end()) return old->second;
    int index = -1;
    std::string given = text_of(texture->relative_filename.length > 0 ? texture->relative_filename : texture->filename);
    std::replace(given.begin(), given.end(), '\\', '/');
    const std::string name = fs::u8path(given).stem().u8string();
    for (const auto& [other, number] : pictures) {
        if (number >= 0 && given == text_of(other->relative_filename.length > 0 ? other->relative_filename : other->filename)) return pictures[texture] = number;
    }
    try {
        Bytes bytes;
        if (texture->content.size > 0) {
            const auto* from = static_cast<const uint8_t*>(texture->content.data);
            bytes.assign(from, from + texture->content.size);
        } else {
            const fs::path found = source.folder.find(source.beside, given);
            if (found.empty()) throw Failure("the file is not there");
            bytes = read_file(found);
        }
        raw.pictures.push_back(read_picture(bytes, name));
        index = int(raw.pictures.size()) - 1;
    } catch (const Failure& wrong) {
        raw.note("left out the picture \"" + name + "\": " + wrong.what());
    }
    return pictures[texture] = index;
}

bool Reading::layer(Material& to, Slot slot, const ufbx_material_map& map, bool inverted) {
    if (!map.texture || !map.texture_enabled) return false;
    const int found = picture(map.texture);
    if (found < 0) return false;
    if (map.texture->has_uv_transform) raw.note("left out how a picture is moved or scaled on a mesh");
    to.layers.push_back(Layer{slot, found, 0, inverted});
    return true;
}

int Reading::material(const ufbx_material* from) {
    if (!from) return -1;
    const auto old = materials.find(from);
    if (old != materials.end()) return old->second;
    const ufbx_material_pbr_maps& pbr = from->pbr;
    Material to;
    to.name = named(from->name, "material " + std::to_string(raw.materials.size() + 1));
    const bool pictured = layer(to, Slot::Colour, pbr.base_color, false);
    const float much = pbr.base_factor.has_value ? float(pbr.base_factor.value_real) : 1;
    if (!pictured) {
        const ufbx_vec4 colour = pbr.base_color.has_value ? pbr.base_color.value_vec4 : ufbx_vec4{{{0.8, 0.8, 0.8, 1}}};
        for (int i = 0; i < 3; i++) to.colour[i] = std::clamp(float(colour.v[i]) * much, 0.0f, 1.0f);
    }
    to.roughness = pbr.roughness.has_value ? std::clamp(float(pbr.roughness.value_real), 0.0f, 1.0f) : 0.7f;
    to.metal = from->features.metalness.enabled && pbr.metalness.has_value ? std::clamp(float(pbr.metalness.value_real), 0.0f, 1.0f) : 0.0f;
    if (layer(to, Slot::Roughness, pbr.roughness, false) || layer(to, Slot::Roughness, pbr.glossiness, true)) to.roughness = 1;
    if (layer(to, Slot::Metal, pbr.metalness, false)) to.metal = 1;
    layer(to, Slot::Normal, pbr.normal_map.texture ? pbr.normal_map : from->fbx.normal_map, false);
    if (!pbr.normal_map.texture && !from->fbx.normal_map.texture && from->fbx.bump.texture) raw.note("left out a height picture (bump)");
    layer(to, Slot::Occlusion, pbr.ambient_occlusion, false);
    const float glow = pbr.emission_factor.has_value ? float(pbr.emission_factor.value_real) : 1;
    if (layer(to, Slot::Glow, pbr.emission_color, false)) {
        std::fill_n(to.emission, 3, 1.0f);
        to.energy = glow;
    } else if (pbr.emission_color.has_value) {
        for (int i = 0; i < 3; i++) to.emission[i] = std::max(float(pbr.emission_color.value_vec3.v[i]), 0.0f);
        to.energy = glow;
    }
    if (layer(to, Slot::Opacity, pbr.opacity, false)) {
        to.cutoff = 0.5f;
    } else if (pbr.opacity.has_value) {
        const float opacity = float(pbr.opacity.value_vec3.x);
        if (opacity > 0.001f && opacity < 0.999f) {
            to.colour[3] = opacity;
            to.clear = true;
        }
    }
    to.both_sides = from->features.double_sided.enabled;
    to.unlit = from->features.unlit.enabled;
    raw.materials.push_back(std::move(to));
    return materials[from] = int(raw.materials.size()) - 1;
}

int Reading::skin(const ufbx_skin_deformer& from) {
    const auto old = skins.find(&from);
    if (old != skins.end()) return old->second;
    Skin to;
    for (const ufbx_skin_cluster* cluster : from.clusters) {
        to.joints.push_back(cluster->bone_node ? int(cluster->bone_node->typed_id) : 0);
        const ufbx_matrix& m = cluster->geometry_to_bone;
        for (int row = 0; row < 3; row++) for (int column = 0; column < 4; column++) to.inverse.push_back(float(m.cols[column].v[row]));
    }
    raw.skins.push_back(std::move(to));
    return skins[&from] = int(raw.skins.size()) - 1;
}

std::vector<int> Reading::parts(const ufbx_node& node) {
    std::vector<int> made;
    const ufbx_mesh& mesh = *node.mesh;
    if (mesh.num_vertices > MOST_CORNERS || mesh.num_triangles > MOST_CORNERS) throw Failure("more than 20 million corners");
    const ufbx_skin_deformer* deformer = mesh.skin_deformers.count > 0 ? mesh.skin_deformers.data[0] : nullptr;
    std::vector<std::string> names;
    std::vector<const ufbx_blend_shape*> shapes;
    for (const ufbx_blend_deformer* blend : mesh.blend_deformers) for (const ufbx_blend_channel* channel : blend->channels) {
        if (!channel->target_shape) continue;
        names.push_back(named(channel->name, "shape " + std::to_string(names.size() + 1)));
        shapes.push_back(channel->target_shape);
    }
    if (shapes.size() > MOST_SHAPES || shapes.size() * mesh.num_vertices * 6 > MOST_MOVES) { raw.note("left out the shapes of a mesh: there are too many"); names.clear(); shapes.clear(); }
    std::vector<uint32_t> corners_of_face(std::max<size_t>(mesh.max_face_triangles, 1) * 3);
    for (const ufbx_mesh_part& from : mesh.material_parts) {
        if (from.num_triangles == 0) continue;
        Part to;
        to.name = named(mesh.name, named(node.name, "mesh " + std::to_string(mesh.typed_id + 1)));
        if (mesh.material_parts.count > 1) to.name += " " + std::to_string(from.index + 1);
        const ufbx_material_list& list = node.materials.count > from.index ? node.materials : mesh.materials;
        to.material = from.index < list.count ? material(list.data[from.index]) : -1;
        to.normals = mesh.vertex_normal.exists;
        to.uvs = mesh.vertex_uv.exists;
        to.colours = mesh.vertex_color.exists;
        to.skinned = deformer != nullptr;
        for (uint32_t face : from.face_indices) {
            const uint32_t count = ufbx_triangulate_face(corners_of_face.data(), corners_of_face.size(), &mesh, mesh.faces.data[face]);
            for (uint32_t i = 0; i < count * 3; i++) {
                const uint32_t at = corners_of_face[i];
                Corner corner;
                const ufbx_vec3 place = ufbx_get_vertex_vec3(&mesh.vertex_position, at);
                for (int k = 0; k < 3; k++) corner.place[k] = float(place.v[k]);
                if (to.normals) {
                    const ufbx_vec3 normal = ufbx_get_vertex_vec3(&mesh.vertex_normal, at);
                    for (int k = 0; k < 3; k++) corner.normal[k] = float(normal.v[k]);
                }
                if (to.uvs) {
                    const ufbx_vec2 uv = ufbx_get_vertex_vec2(&mesh.vertex_uv, at);
                    corner.uv[0] = float(uv.x);
                    corner.uv[1] = 1 - float(uv.y);
                }
                if (to.colours) {
                    const ufbx_vec4 colour = ufbx_get_vertex_vec4(&mesh.vertex_color, at);
                    for (int k = 0; k < 4; k++) corner.colour[k] = float(colour.v[k]);
                }
                const uint32_t vertex = mesh.vertex_indices.data[at];
                if (!shapes.empty()) corner.apart = float(vertex + 1);
                if (deformer && vertex < deformer->vertices.count) {
                    const ufbx_skin_vertex& skinned = deformer->vertices.data[vertex];
                    if (skinned.num_weights > 4) raw.note("only the first 4 bones move a corner");
                    for (uint32_t k = 0; k < std::min(skinned.num_weights, 4u); k++) {
                        const ufbx_skin_weight& weight = deformer->weights.data[skinned.weight_begin + k];
                        corner.joints[k] = float(weight.cluster_index);
                        corner.weights[k] = float(weight.weight);
                    }
                }
                to.corners.push_back(corner);
            }
        }
        to.indices.resize(to.corners.size());
        ufbx_vertex_stream stream{to.corners.data(), to.corners.size(), sizeof(Corner)};
        ufbx_error error;
        const size_t kept = ufbx_generate_indices(&stream, 1, to.indices.data(), to.indices.size(), nullptr, &error);
        if (error.type != UFBX_ERROR_NONE) throw Failure("its corners cannot be numbered");
        to.corners.resize(kept);
        if (!shapes.empty()) {
            if (shapes.size() * kept * 6 > MOST_MOVES) throw Failure("its shapes move too many corners");
            std::vector<float> whole(shapes.size() * kept * 6, 0.0f);
            for (size_t s = 0; s < shapes.size(); s++) {
                std::vector<int64_t> place(mesh.num_vertices, -1);
                for (size_t k = 0; k < shapes[s]->num_offsets; k++) if (shapes[s]->offset_vertices.data[k] < place.size()) place[shapes[s]->offset_vertices.data[k]] = int64_t(k);
                for (size_t i = 0; i < kept; i++) {
                    const int64_t k = place[size_t(to.corners[i].apart) - 1];
                    if (k < 0) continue;
                    for (int c = 0; c < 3; c++) {
                        whole[(s * kept + i) * 6 + size_t(c)] = float(shapes[s]->position_offsets.data[k].v[c]);
                        if (size_t(k) < shapes[s]->normal_offsets.count) whole[(s * kept + i) * 6 + 3 + size_t(c)] = float(shapes[s]->normal_offsets.data[k].v[c]);
                    }
                }
            }
            to.shape(names, whole);
        }
        raw.parts.push_back(std::move(to));
        made.push_back(int(raw.parts.size()) - 1);
    }
    return made;
}

void Reading::nodes() {
    std::map<const ufbx_mesh*, std::pair<const ufbx_node*, std::vector<int>>> known;
    for (const ufbx_node* from : scene.nodes) {
        Node to;
        to.name = text_of(from->name);
        if (from->parent) to.parent = int(from->parent->typed_id);
        const ufbx_transform& local = from->local_transform;
        for (int k = 0; k < 3; k++) {
            to.place[k] = float(local.translation.v[k]);
            to.size[k] = float(local.scale.v[k]);
        }
        for (int k = 0; k < 4; k++) to.turn[k] = float(local.rotation.v[k]);
        if (from->light) raw.note("left out lights");
        if (from->camera) raw.note("left out cameras");
        if (from->mesh && from->visible) {
            auto old = known.find(from->mesh);
            const bool same = old != known.end() && std::equal(from->materials.begin(), from->materials.end(), old->second.first->materials.begin(), old->second.first->materials.end());
            to.parts = same ? old->second.second : parts(*from);
            if (!same) known[from->mesh] = {from, to.parts};
            if (from->mesh->skin_deformers.count > 0) to.skin = skin(*from->mesh->skin_deformers.data[0]);
        }
        raw.nodes.push_back(std::move(to));
    }
}

void Reading::clips() {
    uint64_t keys = 0;
    for (const ufbx_anim_stack* stack : scene.anim_stacks) {
        if (stack->time_end - stack->time_begin > 3600) throw Failure("an animation is longer than an hour");
        ufbx_bake_opts options{};
        options.trim_start_time = true;
        ufbx_error error;
        const std::unique_ptr<ufbx_baked_anim, decltype(&ufbx_free_baked_anim)> baked(ufbx_bake_anim(&scene, stack->anim, &options, &error), ufbx_free_baked_anim);
        if (!baked) throw Failure("an animation cannot be read");
        Clip to;
        to.name = named(stack->name, "clip " + std::to_string(raw.clips.size() + 1));
        for (const ufbx_baked_node& node : baked->nodes) {
            const auto take = [&](Path path, const auto& list, int wide) {
                if (list.count == 0) return;
                Track track;
                track.node = int(node.typed_id);
                track.path = path;
                for (const auto& key : list) {
                    track.times.push_back(float(key.time));
                    for (int k = 0; k < wide; k++) track.values.push_back(float(key.value.v[k]));
                }
                keys += list.count;
                if (keys > MOST_KEYS) throw Failure("more than 20 million keys");
                to.length = std::max(to.length, track.times.back());
                to.tracks.push_back(std::move(track));
            };
            if (!node.constant_translation) take(Path::Place, node.translation_keys, 3);
            if (!node.constant_rotation) take(Path::Turn, node.rotation_keys, 4);
            if (!node.constant_scale) take(Path::Size, node.scale_keys, 3);
            if (node.constant_translation && node.translation_keys.count > 0) take(Path::Place, ufbx_baked_vec3_list{node.translation_keys.data, 1}, 3);
            if (node.constant_rotation && node.rotation_keys.count > 0) take(Path::Turn, ufbx_baked_quat_list{node.rotation_keys.data, 1}, 4);
        }
        if (!to.tracks.empty() && to.length > 0) raw.clips.push_back(std::move(to));
    }
}
}

Raw read_fbx(const fs::path& path, const Folder& folder) {
    const Source source{fs::weakly_canonical(path).parent_path(), folder};
    const Bytes bytes = read_file(path);
    const std::string full = fs::weakly_canonical(path).u8string();
    const bool plain = lower(path.extension().u8string()) == ".obj";
    ufbx_load_opts options{};
    options.filename = {full.data(), full.size()};
    options.file_format = plain ? UFBX_FILE_FORMAT_OBJ : UFBX_FILE_FORMAT_FBX;
    options.target_axes = ufbx_axes_right_handed_y_up;
    options.target_unit_meters = 1;
    options.space_conversion = UFBX_SPACE_CONVERSION_MODIFY_GEOMETRY;
    options.geometry_transform_handling = UFBX_GEOMETRY_TRANSFORM_HANDLING_MODIFY_GEOMETRY;
    options.inherit_mode_handling = UFBX_INHERIT_MODE_HANDLING_COMPENSATE;
    options.load_external_files = true;
    options.ignore_missing_external_files = true;
    options.obj_search_mtl_by_filename = true;
    options.open_file_cb.fn = open_beside;
    options.open_file_cb.user = const_cast<Source*>(&source);
    options.temp_allocator.memory_limit = size_t(3) << 30;
    options.result_allocator.memory_limit = size_t(3) << 30;
    options.node_depth_limit = 512;
    options.clean_skin_weights = true;
    options.normalize_normals = true;
    ufbx_error error;
    const std::unique_ptr<ufbx_scene, decltype(&ufbx_free_scene)> scene(ufbx_load_memory(bytes.data(), bytes.size(), &options, &error), ufbx_free_scene);
    if (!scene) throw Failure((plain ? "this OBJ file cannot be read: " : "this FBX file cannot be read: ") + text_of(error.description));
    if (scene->nodes.count > MOST_NODES) throw Failure("more than 100000 nodes");

    Raw raw;
    raw.unit_known = !plain;
    const std::string maker = text_of(scene->metadata.creator);
    if (!maker.empty()) raw.facts["made with"] = maker;
    Reading reading{*scene, raw, source, {}, {}, {}};
    reading.nodes();
    reading.clips();
    return raw;
}
