// The card picks the clusters of very fine meshes for each picture, in four steps: SEE notes which clusters are in the picture and how coarse
// the picture may be for them, SUM adds 64 chunks of 64 clusters, ADD takes the finest picture that there is room for and tells where the triangles
// of each sum begin, and KEEP writes the triangles. Then it hides and runs again as `sieve.glsl` does.
const uint STEPS = 8u;
const uint CELL = 48u;
const uint BLOCK = 17u;
const uint HEAD = 32u;
const uint NO_ROOM = 0xffffffffu;

struct Cluster {
    // The ball from which its own error counts, and the one of the coarser clusters over it.
    vec4 ball;
    vec4 over;
    // The middle of its room and its error; half the size of the room and the error of the coarser ones.
    vec4 middle;
    vec4 extent;
    // Its first index and how many.
    uvec4 place;
};

struct Job {
    vec4 rows[3];
    // Its first chunk, its first sum and how many sums, and whether its corners move by themselves.
    uvec4 to;
};

layout(std430, set = 0, binding = 0) readonly buffer All { Cluster clusters[]; };
layout(std430, set = 0, binding = 1) readonly buffer Indices { uint indices[]; };
// The job, the first cluster and how many. After all of them for each sum: its first chunk and how many.
layout(std430, set = 0, binding = 2) readonly buffer Chunks { uvec4 chunks[]; };
// `all`: how many chunks, the indices that a picture has room for, how many jobs, the first draw. `sums`: how many sums and pictures.
layout(std140, set = 0, binding = 3) uniform Jobs { uvec4 all; uvec4 sums; Job jobs[64]; };
layout(std430, set = 0, binding = 5) buffer Cells { uint cells[]; };
layout(std430, set = 0, binding = 6) buffer Kept { uint kept[]; };
layout(std430, set = 0, binding = 7) buffer Draws { uint draws[]; };
layout(std430, set = 0, binding = 8) buffer Seen { uvec4 seen_before[]; };

// In the head stands which step each picture took. A cell has a word for two clusters, then the indices for each step: all in the picture, and those to paint now.
// After all cells the sums of both, and where the triangles of each begin.
uint cell_of(uint view, uint chunk) { return HEAD + (view * all.x + chunk) * CELL; }
uint sum_of(uint view, uint sum) { return HEAD + sums.y * all.x * CELL + (view * sums.x + sum) * BLOCK; }

#ifdef SEE
layout(local_size_x = 64) in;

shared uint notes[64];
shared uint in_picture[64];

// The first step at which so many metres are too small to see.
uint step_of(float error, float metres) {
    for (uint i = 0u; i < STEPS; i++) if (error <= metres * float(1u << i)) return i;
    return STEPS;
}

void main() {
    uvec4 chunk = chunks[gl_WorkGroupID.x];
    uint at = gl_LocalInvocationID.x;
    uint note = 0u;
    in_picture[at] = 0u;
    if (at < chunk.z) {
        uint one = chunk.y + at;
        mat4 model = transpose(mat4(jobs[chunk.x].rows[0], jobs[chunk.x].rows[1], jobs[chunk.x].rows[2], vec4(0.0, 0.0, 0.0, 1.0)));
        float scale = max(length(model[0].xyz), max(length(model[1].xyz), length(model[2].xyz)));
        uint from = step_of(clusters[one].middle.w * scale, unseen(EYE, (model * vec4(clusters[one].ball.xyz, 1.0)).xyz, clusters[one].ball.w * scale));
        uint to = step_of(clusters[one].extent.w * scale, unseen(EYE, (model * vec4(clusters[one].over.xyz, 1.0)).xyz, clusters[one].over.w * scale));
        vec3 middle = (model * vec4(clusters[one].middle.xyz, 1.0)).xyz;
        mat3 half_axes = mat3(model[0].xyz * clusters[one].extent.x, model[1].xyz * clusters[one].extent.y, model[2].xyz * clusters[one].extent.z);
        float ball = jobs[chunk.x].to.w == 1u ? (length(half_axes[0]) + length(half_axes[1]) + length(half_axes[2])) * 2.0 + 2.0 : 0.0;
#ifdef LATE
        bool wanted = from <= cells[0] && cells[0] < to;
#else
        bool wanted = from < to;
#endif
        if (wanted && caught(EYE, middle, half_axes, ball)) {
            bool now = true;
#ifdef LATE
            if (hidden(middle, half_axes, ball)) now = false;
            else {
                in_picture[at] = 1u;
                now = (seen_before[gl_WorkGroupID.x][2u + at / 32u] >> (at % 32u) & 1u) == 0u;
            }
#else
            if (EYE == 0u && late.x > 0u) now = (seen_before[gl_WorkGroupID.x][at / 32u] >> (at % 32u) & 1u) == 1u;
#endif
            note = 1u | from << 1u | to << 5u | (now ? 1u << 9u : 0u);
        }
    }
    notes[at] = note;
    barrier();
    uint cell = cell_of(VIEW, gl_WorkGroupID.x);
    if (at < 32u) cells[cell + at] = notes[at * 2u] | notes[at * 2u + 1u] << 16u;
    if (at < STEPS) {
        uint whole = 0u;
        uint painted = 0u;
        for (uint i = 0u; i < chunk.z; i++) {
            uint other = notes[i];
            if ((other & 1u) == 0u || at < (other >> 1u & 15u) || at >= (other >> 5u & 15u)) continue;
            whole += clusters[chunk.y + i].place.y;
            if ((other >> 9u & 1u) == 1u) painted += clusters[chunk.y + i].place.y;
        }
        cells[cell + 32u + at] = whole;
        cells[cell + 40u + at] = painted;
    }
#ifdef LATE
    if (at == 0u) {
        uvec2 mask = uvec2(0u);
        for (uint i = 0u; i < 64u; i++) mask[i / 32u] |= in_picture[i] << (i % 32u);
        seen_before[gl_WorkGroupID.x].xy = mask;
    }
#endif
}
#endif

#ifdef SUM
layout(local_size_x = 16) in;

void main() {
    uvec4 some = chunks[all.x + gl_WorkGroupID.x];
    uint at = gl_LocalInvocationID.x;
    uint count = 0u;
    for (uint i = 0u; i < some.y; i++) count += cells[cell_of(VIEW, some.x + i) + 32u + at];
    cells[sum_of(VIEW, gl_WorkGroupID.x) + at] = count;
}
#endif

#ifdef ADD
layout(local_size_x = 1) in;

void main() {
#ifdef LATE
    uint picked = cells[0];
#else
    uint picked = 0u;
    for (; picked < STEPS - 1u; picked++) {
        uint whole = 0u;
        for (uint i = 0u; i < sums.x && whole <= all.y; i++) whole += cells[sum_of(VIEW, i) + picked];
        if (whole <= all.y) break;
    }
#endif
    cells[VIEW] = picked;
    uint count = 0u;
    for (uint job = 0u; job < all.z; job++) {
        uint start = count;
        for (uint i = jobs[job].to.y; i < jobs[job].to.y + jobs[job].to.z; i++) {
            uint sum = sum_of(VIEW, i);
            uint more = cells[sum + STEPS + picked];
            bool fits = count + more <= all.y;
            cells[sum + 16u] = fits ? count : NO_ROOM;
            if (fits) count += more;
        }
        uint draw = (all.w + VIEW * all.z + job) * 6u;
        draws[draw] = count - start;
        draws[draw + 2u] = VIEW * all.y + start;
    }
}
#endif

#ifdef KEEP
layout(local_size_x = 64) in;

shared uint sizes[64];
shared uint begin;

void main() {
    uvec4 chunk = chunks[gl_WorkGroupID.x];
    uint at = gl_LocalInvocationID.x;
    uint cell = cell_of(VIEW, gl_WorkGroupID.x);
    uint picked = cells[VIEW];
    uint note = cells[cell + at / 2u] >> (at % 2u * 16u) & 0xffffu;
    uint first = jobs[chunk.x].to.x;
    uint before = (gl_WorkGroupID.x - first) % 64u;
    uint sum = cells[sum_of(VIEW, jobs[chunk.x].to.y + (gl_WorkGroupID.x - first) / 64u) + 16u];
    bool painted = (note >> 9u & 1u) == 1u && picked >= (note >> 1u & 15u) && picked < (note >> 5u & 15u) && sum != NO_ROOM;
    sizes[at] = painted ? clusters[chunk.y + at].place.y : 0u;
    if (at == 0u) {
        uint count = VIEW * all.y + sum;
        for (uint i = 1u; i <= before; i++) count += cells[cell_of(VIEW, gl_WorkGroupID.x - i) + 40u + picked];
        begin = count;
    }
    barrier();
#ifndef LATE
    if (at == 0u && VIEW == 0u) {
        uvec2 mask = uvec2(0u);
        for (uint i = 0u; i < 64u; i++) if (sizes[i] > 0u) mask[i / 32u] |= 1u << (i % 32u);
        seen_before[gl_WorkGroupID.x].zw = mask;
    }
#endif
    if (!painted) return;
    uint to = begin;
    for (uint i = 0u; i < at; i++) to += sizes[i];
    uint from = clusters[chunk.y + at].place.x;
    for (uint i = 0u; i < sizes[at]; i++) kept[to + i] = indices[from + i];
}
#endif
