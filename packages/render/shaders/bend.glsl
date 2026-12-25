// Moves the triangles of a mesh by its bones and its shapes, for each copy of a model: first BEND, then BOX for the tree without hardware rays.
// `rays.blood` says how the rows lie, and `vertex` of a model in the bloodbit package does the same for the picture without rays.
struct Chunk {
    // The first row of the mesh as in its file, the first row of the copy, how many triangles, and the rows of the tree.
    uvec4 place;
    // The first bone, where the shapes of the copy are, the first triangle, and whether the copy has no last picture.
    uvec4 more;
};

layout(std430, set = 0, binding = 0) buffer World { vec4 rows[]; };
layout(std430, set = 0, binding = 1) readonly buffer Chunks { Chunk chunks[]; };
layout(set = 0, binding = 2) uniform texture2D bones;
layout(set = 0, binding = 3) uniform texture2D moves;

const uint CHUNK = 64u;
layout(local_size_x = 64) in;

#ifdef BEND
shared vec3 lows[64];
shared vec3 highs[64];

vec4 bone_row(int bone, int row) { return texelFetch(bones, ivec2((bone % 256) * 3 + row, bone / 256), 0); }

vec3 move_at(int at) { return texelFetch(moves, ivec2(at % 1024, at / 1024), 0).xyz; }

vec2 folded(vec3 n) {
    n /= abs(n.x) + abs(n.y) + abs(n.z);
    vec2 side = vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
    return n.z >= 0.0 ? n.xy : (1.0 - abs(n.yx)) * side;
}

vec3 unfolded(vec2 f) {
    vec3 n = vec3(f, 1.0 - abs(f.x) - abs(f.y));
    float back = max(-n.z, 0.0);
    n.xy += vec2(n.x >= 0.0 ? -back : back, n.y >= 0.0 ? -back : back);
    return normalize(n);
}

void bend(vec4 custom, int first, int shapes, inout vec3 place, inout vec3 normal) {
    int corner = int(custom.w + 0.5);
    if (shapes > 0 && corner > 0) {
        for (int i = 0; i < 12; i++) {
            vec4 pair = bone_row(shapes - 1 + i / 6, (i % 6) / 2);
            vec2 one = i % 2 == 0 ? pair.xy : pair.zw;
            if (one.y == 0.0) break;
            int at = int(one.x + 0.5) + (corner - 1) * 2;
            place += move_at(at) * one.y;
            normal += move_at(at + 1) * one.y;
        }
    }
    uint shares = uint(custom.z + 0.5);
    uvec4 share = uvec4(shares & 255u, (shares >> 8) & 255u, shares >> 16, 0u);
    share.w = 255u - share.x - share.y - share.z;
    uvec2 pairs = uvec2(custom.xy + 0.5);
    uvec4 which = uvec4(pairs.x & 1023u, pairs.x >> 10, pairs.y & 1023u, pairs.y >> 10);
    vec4 x = vec4(0.0), y = vec4(0.0), z = vec4(0.0);
    for (int i = 0; i < 4; i++) {
        if (share[i] == 0u) continue;
        float part = float(share[i]) / 255.0;
        int bone = first + int(which[i]);
        x += bone_row(bone, 0) * part;
        y += bone_row(bone, 1) * part;
        z += bone_row(bone, 2) * part;
    }
    place = vec3(dot(x, vec4(place, 1.0)), dot(y, vec4(place, 1.0)), dot(z, vec4(place, 1.0)));
    normal = vec3(dot(x.xyz, normal), dot(y.xyz, normal), dot(z.xyz, normal));
}

void main() {
    uvec4 job = chunks[gl_WorkGroupID.x].place, more = chunks[gl_WorkGroupID.x].more;
    uint own = gl_LocalInvocationID.x;
    uint triangle = more.z + own;
    uint count = job.z;
    lows[own] = vec3(1e30);
    highs[own] = vec3(-1e30);
    if (triangle < count) {
        uint from = job.x + 3u * triangle, to = job.y + 3u * triangle;
        uint normals = 3u * count, end = 6u * count + job.w;
        vec3 places[3], ways[3];
        for (uint j = 0u; j < 3u; j++) {
            places[j] = rows[from + j].xyz;
            ways[j] = unfolded(rows[from + normals + j].xy);
            bend(rows[from + end + j], int(more.x), int(more.y), places[j], ways[j]);
            lows[own] = min(lows[own], places[j]);
            highs[own] = max(highs[own], places[j]);
        }
        vec3 face = cross(places[2] - places[0], places[1] - places[0]);
        if (dot(face, face) == 0.0) face = vec3(0.0, 1.0, 0.0);
        for (uint j = 0u; j < 3u; j++) {
            rows[to + end + j] = more.w > 0u ? vec4(places[j], 0.0) : vec4(rows[to + j].xyz, 0.0);
            rows[to + j] = vec4(places[j], rows[from + j].w);
            rows[to + normals + j] = vec4(folded(dot(ways[j], ways[j]) < 1e-8 ? face : ways[j]), rows[from + normals + j].zw);
        }
    }
    barrier();
    if (own > 0u || job.w == 0u) return;
    vec3 low = lows[0], high = highs[0];
    for (int i = 1; i < 64; i++) { low = min(low, lows[i]); high = max(high, highs[i]); }
    uint at = job.y + 9u * count + job.w + 2u * (more.z / CHUNK);
    rows[at] = vec4(low, 0.0);
    rows[at + 1u] = vec4(high, 0.0);
}
#endif

#ifdef BOX
// The first triangle of all that is below a box. The triangles below it follow each other.
uint first_of(uint node) {
    for (int i = 0; i < 64 && rows[node + 1u].w == 0.0; i++) node += 2u;
    return uint(rows[node + 1u].w) >> 3;
}

void main() {
    uvec4 job = chunks[gl_WorkGroupID.x].place, more = chunks[gl_WorkGroupID.x].more;
    uint count = job.z, length = job.w;
    uint tree = job.x + 6u * count, to = job.y + 6u * count, boxes = job.y + 9u * count + length;
    // A tree has less than two boxes for each triangle.
    for (uint side = 0u; side < 2u; side++) {
        uint node = 2u * (2u * (more.z + gl_LocalInvocationID.x) + side);
        if (node >= length) return;
        uint past = uint(rows[tree + node].w);
        uint end = past < length ? first_of(tree + past) : count;
        vec3 low = vec3(1e30), high = vec3(-1e30);
        for (uint i = first_of(tree + node); i < end;) {
            if (i % CHUNK == 0u && min(i + CHUNK, count) <= end) {
                low = min(low, rows[boxes + i / CHUNK * 2u].xyz);
                high = max(high, rows[boxes + i / CHUNK * 2u + 1u].xyz);
                i += CHUNK;
                continue;
            }
            for (uint j = 0u; j < 3u; j++) {
                vec3 place = rows[job.y + 3u * i + j].xyz;
                low = min(low, place);
                high = max(high, place);
            }
            i++;
        }
        rows[to + node] = vec4(low, rows[tree + node].w);
        rows[to + node + 1u] = vec4(high, rows[tree + node + 1u].w);
    }
}
#endif
