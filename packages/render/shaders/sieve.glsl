// The card picks the copies that a picture needs, in three steps: SEE notes for each copy whether it is in the picture and how fine,
// ADD tells where the copies of each group of 64 begin, and KEEP writes them. The order of the copies stays the same.
const uint LEVELS = 8u;

struct Job {
    // The place of its first row, how many copies, its first cell, how many levels.
    uvec4 place;
    // Where its kept rows and its draws begin, whether its corners move by themselves, and what marks a row that moved.
    uvec4 to;
    vec4 middle;
    vec4 extent;
    vec4 edges[2];
};

struct Eye {
    vec4 sides[4];
    // The sides of one step of the shadows of the sun.
    vec4 step_sides[4];
    // w: 1 when shadows on the ground count.
    vec4 sun;
    vec4 at;
    // The height of the ground, whether there is a step, the metres of a pixel, whether they grow with the way to the eye.
    vec4 more;
    // The metres of a pixel in a shadow picture.
    vec4 pixel;
};

layout(std430, set = 0, binding = 0) readonly buffer Rows { vec4 rows[]; };
layout(std430, set = 0, binding = 1) readonly buffer Jobs { Job jobs[]; };
layout(std430, set = 0, binding = 2) readonly buffer Chunks { uvec2 chunks[]; };
layout(std140, set = 0, binding = 3) uniform Eyes { Eye eyes[29]; };
layout(std430, set = 0, binding = 4) buffer Cells { uint cells[]; };
layout(std430, set = 0, binding = 5) buffer Kept { uint kept[]; };
layout(std430, set = 0, binding = 6) buffer Draws { uint draws[]; };

uint chunks_of(uint job) { return (jobs[job].place.y + 63u) / 64u; }

uint cell_of(uint job, uint view, uint chunk, uint level) { return (jobs[job].place.z + (view * chunks_of(job) + chunk) * jobs[job].place.w + level) * 3u; }

#ifdef SEE
layout(local_size_x = 64) in;

shared uint levels_seen[64];

// How far the copy reaches along a direction.
float reach_along(vec3 way, mat3 half_axes, float ball) {
    return ball > 0.0 ? length(way) * ball : dot(abs(way * half_axes), vec3(1.0));
}

bool inside(vec4 side, vec3 middle, mat3 half_axes, float ball) { return dot(side.xyz, middle) + side.w - reach_along(side.xyz, half_axes, ball) <= 0.0; }

bool caught(uint view, vec3 middle, mat3 half_axes, float ball) {
    if (eyes[view].more.y > 0.0) for (int i = 0; i < 4; i++) if (!inside(eyes[view].step_sides[i], middle, half_axes, ball)) return false;
    for (int i = 0; i < 4; i++) {
        vec4 side = eyes[view].sides[i];
        if (inside(side, middle, half_axes, ball)) continue;
        if (eyes[view].sun.w > 0.0) {
            float slide = dot(side.xyz, eyes[view].sun.xyz) / eyes[view].sun.y;
            if (slide > 0.0 && inside(vec4(side.x, side.y - slide, side.z, side.w + slide * eyes[view].more.x), middle, half_axes, ball)) continue;
        }
        return false;
    }
    return true;
}

void main() {
    uvec2 chunk = chunks[gl_WorkGroupID.x];
    uint view = gl_WorkGroupID.y;
    uint job = chunk.x;
    uint one = chunk.y * 64u + gl_LocalInvocationID.x;
    uint seen = LEVELS;
    if (one < jobs[job].place.y) {
        uint row = (jobs[job].place.x + one) * 5u;
        mat4 model = transpose(mat4(rows[row], rows[row + 1u], rows[row + 2u], vec4(0.0, 0.0, 0.0, 1.0)));
        vec3 middle = (model * vec4(jobs[job].middle.xyz, 1.0)).xyz;
        mat3 half_axes = mat3(model[0].xyz * jobs[job].extent.x, model[1].xyz * jobs[job].extent.y, model[2].xyz * jobs[job].extent.z);
        float ball = length(half_axes[0]) + length(half_axes[1]) + length(half_axes[2]);
        float scale = max(length(model[0].xyz), max(length(model[1].xyz), length(model[2].xyz)));
        float pixel = eyes[view].pixel.x;
        if (scale > 0.0 && ball > pixel * 0.5 && caught(view, middle, half_axes, jobs[job].to.z == 1u ? ball * 2.0 + 2.0 : 0.0)) {
            float metres = eyes[view].more.w > 0.0 ? eyes[view].more.z * max(distance(middle, eyes[view].at.xyz) - ball, 0.0) : eyes[view].more.z;
            metres = max(metres, pixel);
            seen = 0u;
            for (uint level = 1u; level < jobs[job].place.w; level++) if (jobs[job].edges[level / 4u][level % 4u] * scale <= metres) seen = level;
        }
    }
    levels_seen[gl_LocalInvocationID.x] = seen;
    barrier();
    if (gl_LocalInvocationID.x < jobs[job].place.w) {
        uvec2 mask = uvec2(0u);
        for (uint i = 0u; i < 64u; i++) if (levels_seen[i] == gl_LocalInvocationID.x) mask[i / 32u] |= 1u << (i % 32u);
        uint cell = cell_of(job, view, chunk.y, gl_LocalInvocationID.x);
        cells[cell] = mask.x;
        cells[cell + 1u] = mask.y;
    }
}
#endif

#ifdef ADD
layout(local_size_x = 8) in;

void main() {
    uint job = gl_WorkGroupID.x;
    uint level = gl_LocalInvocationID.x;
    if (level >= jobs[job].place.w) return;
    uint count = 0u;
    for (uint chunk = 0u; chunk < chunks_of(job); chunk++) {
        uint cell = cell_of(job, gl_WorkGroupID.y, chunk, level);
        cells[cell + 2u] = count;
        count += uint(bitCount(cells[cell])) + uint(bitCount(cells[cell + 1u]));
    }
    draws[(jobs[job].to.y + gl_WorkGroupID.y * jobs[job].place.w + level) * 6u + 1u] = count;
}
#endif

#ifdef KEEP
layout(local_size_x = 64) in;

void main() {
    uvec2 chunk = chunks[gl_WorkGroupID.x];
    uint view = gl_WorkGroupID.y;
    uint job = chunk.x;
    uint at = gl_LocalInvocationID.x;
    uint one = chunk.y * 64u + at;
    if (one >= jobs[job].place.y) return;
    uint below = (1u << (at % 32u)) - 1u;
    for (uint level = 0u; level < jobs[job].place.w; level++) {
        uint cell = cell_of(job, view, chunk.y, level);
        uvec2 mask = uvec2(cells[cell], cells[cell + 1u]);
        if ((mask[at / 32u] >> (at % 32u) & 1u) == 0u) continue;
        uint before = at < 32u ? uint(bitCount(mask.x & below)) : uint(bitCount(mask.x)) + uint(bitCount(mask.y & below));
        kept[jobs[job].to.x + (view * jobs[job].place.w + level) * jobs[job].place.y + cells[cell + 2u] + before] = jobs[job].place.x + one | jobs[job].to.w;
        return;
    }
}
#endif
