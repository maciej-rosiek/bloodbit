// The card picks the copies that a picture needs, in three steps: SEE notes for each copy whether it is in the picture and how fine,
// ADD tells where the copies of each group of 64 begin, and KEEP writes them. The order of the copies stays the same.
// When the card hides, the camera first gets only what was seen in the last picture. With LATE the three steps run again after that is
// painted: what does not lie behind it goes into a list of its own, the last one.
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

layout(std430, set = 0, binding = 0) readonly buffer Rows { vec4 rows[]; };
layout(std430, set = 0, binding = 1) readonly buffer Jobs { Job jobs[]; };
layout(std430, set = 0, binding = 2) readonly buffer Chunks { uvec2 chunks[]; };
layout(std430, set = 0, binding = 4) buffer Cells { uint cells[]; };
layout(std430, set = 0, binding = 5) buffer Kept { uint kept[]; };
layout(std430, set = 0, binding = 6) buffer Draws { uint draws[]; };
// For each group of 64: what was seen in the last picture, and what is painted already in this one.
layout(std430, set = 0, binding = 7) buffer Seen { uvec4 seen_before[]; };
uint chunks_of(uint job) { return (jobs[job].place.y + 63u) / 64u; }

uint cell_of(uint job, uint view, uint chunk, uint level) { return (jobs[job].place.z + (view * chunks_of(job) + chunk) * jobs[job].place.w + level) * 3u; }

#ifdef SEE
layout(local_size_x = 64) in;

shared uint levels_seen[64];
#ifdef LATE
shared uint in_picture[64];
#endif

// The room around a copy whose corners move by themselves, or 0.
float ball_of(uint job, float ball) { return jobs[job].to.z == 1u ? ball * 2.0 + 2.0 : 0.0; }

void main() {
    uvec2 chunk = chunks[gl_WorkGroupID.x];
    uint view = VIEW;
    uint eye = EYE;
    uint job = chunk.x;
    uint one = chunk.y * 64u + gl_LocalInvocationID.x;
    uint seen = LEVELS;
    vec3 middle = vec3(0.0);
    mat3 half_axes = mat3(0.0);
    float ball = 0.0;
    if (one < jobs[job].place.y) {
        uint row = (jobs[job].place.x + one) * 5u;
        mat4 model = transpose(mat4(rows[row], rows[row + 1u], rows[row + 2u], vec4(0.0, 0.0, 0.0, 1.0)));
        middle = (model * vec4(jobs[job].middle.xyz, 1.0)).xyz;
        half_axes = mat3(model[0].xyz * jobs[job].extent.x, model[1].xyz * jobs[job].extent.y, model[2].xyz * jobs[job].extent.z);
        ball = length(half_axes[0]) + length(half_axes[1]) + length(half_axes[2]);
        float scale = max(length(model[0].xyz), max(length(model[1].xyz), length(model[2].xyz)));
        float pixel = eyes[eye].pixel.x;
        if (scale > 0.0 && ball > pixel * 0.5 && caught(eye, middle, half_axes, ball_of(job, ball))) {
            float metres = unseen(eye, middle, ball);
            seen = 0u;
            for (uint level = 1u; level < jobs[job].place.w; level++) if (jobs[job].edges[level / 4u][level % 4u] * scale <= metres) seen = level;
        }
    }
    uint word = gl_LocalInvocationID.x / 32u;
    uint bit = gl_LocalInvocationID.x % 32u;
#ifdef LATE
    in_picture[gl_LocalInvocationID.x] = 0u;
    if (seen < LEVELS) {
        if (hidden(middle, half_axes, ball_of(job, ball))) seen = LEVELS;
        else {
            in_picture[gl_LocalInvocationID.x] = 1u;
            if ((seen_before[gl_WorkGroupID.x][2u + word] >> bit & 1u) == 1u) seen = LEVELS;
        }
    }
#else
    if (view == 0u && late.x > 0u && (seen_before[gl_WorkGroupID.x][word] >> bit & 1u) == 0u) seen = LEVELS;
#endif
    levels_seen[gl_LocalInvocationID.x] = seen;
    barrier();
    if (gl_LocalInvocationID.x == 0u) {
#ifdef LATE
        uvec2 mask = uvec2(0u);
        for (uint i = 0u; i < 64u; i++) mask[i / 32u] |= in_picture[i] << (i % 32u);
        seen_before[gl_WorkGroupID.x].xy = mask;
#else
        uvec2 mask = uvec2(0u);
        for (uint i = 0u; i < 64u; i++) if (levels_seen[i] < LEVELS) mask[i / 32u] |= 1u << (i % 32u);
        if (view == 0u) seen_before[gl_WorkGroupID.x].zw = mask;
#endif
    }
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
        uint cell = cell_of(job, VIEW, chunk, level);
        cells[cell + 2u] = count;
        count += uint(bitCount(cells[cell])) + uint(bitCount(cells[cell + 1u]));
    }
    draws[(jobs[job].to.y + VIEW * jobs[job].place.w + level) * 6u + 1u] = count;
}
#endif

#ifdef KEEP
layout(local_size_x = 64) in;

void main() {
    uvec2 chunk = chunks[gl_WorkGroupID.x];
    uint view = VIEW;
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
