layout(location = 0) out vec4 painted;
layout(set = 0, binding = 0) uniform sampler smooth_sampler;

#ifdef FROM_PANORAMA
layout(set = 0, binding = 1) uniform texture2D panorama;
layout(std140, set = 0, binding = 2) uniform Numbers { float turn; float energy; };

void main() {
    vec3 way = engine_way_at(gl_FragCoord.xy, 512.0);
    vec2 at = engine_panorama_at(way, turn);
    vec3 light = vec3(0.0);
    vec2 step = vec2(1.0 / 2048.0, 1.0 / 1024.0);
    for (int y = 0; y < 2; y++) for (int x = 0; x < 2; x++) light += textureLod(sampler2D(panorama, smooth_sampler), vec2(fract(at.x + (float(x) - 0.5) * step.x), at.y + (float(y) - 0.5) * step.y), 0.0).rgb;
    painted = vec4(min(light * 0.25 * energy, vec3(100.0)), 1.0);
}
#endif

#ifdef FROM_FACES
layout(set = 0, binding = 1) uniform texture2D right;
layout(set = 0, binding = 2) uniform texture2D left;
layout(set = 0, binding = 3) uniform texture2D above;
layout(set = 0, binding = 4) uniform texture2D below;
layout(set = 0, binding = 5) uniform texture2D back;
layout(set = 0, binding = 6) uniform texture2D ahead;
layout(std140, set = 0, binding = 7) uniform Numbers { mat4 views[6]; };

void main() {
    vec3 way = engine_way_at(gl_FragCoord.xy, 512.0);
    vec3 far = abs(way);
    int face = far.x >= far.y && far.x >= far.z ? (way.x > 0.0 ? 0 : 1) : far.y >= far.z ? (way.y > 0.0 ? 2 : 3) : (way.z > 0.0 ? 4 : 5);
    vec4 clip = views[face] * vec4(way, 1.0);
    vec2 at = vec2(clip.x, -clip.y) / clip.w * 0.5 + 0.5;
    vec3 light;
    if (face == 0) light = textureLod(sampler2D(right, smooth_sampler), at, 0.0).rgb;
    else if (face == 1) light = textureLod(sampler2D(left, smooth_sampler), at, 0.0).rgb;
    else if (face == 2) light = textureLod(sampler2D(above, smooth_sampler), at, 0.0).rgb;
    else if (face == 3) light = textureLod(sampler2D(below, smooth_sampler), at, 0.0).rgb;
    else if (face == 4) light = textureLod(sampler2D(back, smooth_sampler), at, 0.0).rgb;
    else light = textureLod(sampler2D(ahead, smooth_sampler), at, 0.0).rgb;
    painted = vec4(min(light, vec3(100.0)), 1.0);
}
#endif

// A quarter as wide and high: each pixel is the mean of sixteen.
#ifdef SMALLER
layout(set = 0, binding = 1) uniform texture2D larger;

void main() {
    ivec2 at = ivec2(gl_FragCoord.xy) * 4;
    vec3 light = vec3(0.0);
    for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++) light += texelFetch(larger, at + ivec2(x, y), 0).rgb;
    painted = vec4(light / 16.0, 1.0);
}
#endif

#ifdef ROUGHER
layout(set = 0, binding = 1) uniform texture2D sharp;
layout(set = 0, binding = 2) uniform texture2D small;
layout(set = 0, binding = 3) uniform texture2D tiny;

const int MANY = 512;

vec2 spread_out(int i) {
    uint bits = uint(i);
    bits = (bits << 16u) | (bits >> 16u);
    bits = ((bits & 0x55555555u) << 1u) | ((bits & 0xAAAAAAAAu) >> 1u);
    bits = ((bits & 0x33333333u) << 2u) | ((bits & 0xCCCCCCCCu) >> 2u);
    bits = ((bits & 0x0F0F0F0Fu) << 4u) | ((bits & 0xF0F0F0F0u) >> 4u);
    bits = ((bits & 0x00FF00FFu) << 8u) | ((bits & 0xFF00FF00u) >> 8u);
    return vec2((float(i) + 0.5) / float(MANY), float(bits) * 2.3283064365386963e-10);
}

// The smaller pictures have no rim of their own: a pixel of them covers 4 or 16 of the large one. The rougher, the smaller: so few samples give no noise.
vec3 seen(vec3 way, int tile) {
    vec2 at = engine_pixel_of(way, 512.0) / 512.0;
    return tile < 2 ? textureLod(sampler2D(small, smooth_sampler), at, 0.0).rgb : textureLod(sampler2D(tiny, smooth_sampler), at, 0.0).rgb;
}

void main() {
    int tile = -1;
    for (int i = 0; i < 6; i++) {
        vec2 at = gl_FragCoord.xy - ENGINE_AROUND_TILES[i].xy;
        if (at.x >= 0.0 && at.y >= 0.0 && at.x < ENGINE_AROUND_TILES[i].z && at.y < ENGINE_AROUND_TILES[i].z) tile = i;
    }
    painted = vec4(0.0);
    if (tile < 0) return;
    vec2 pixel = gl_FragCoord.xy - ENGINE_AROUND_TILES[tile].xy;
    if (tile == 0) { painted = texelFetch(sharp, ivec2(pixel), 0); return; }
    vec3 normal = engine_way_at(pixel, ENGINE_AROUND_TILES[tile].z);
    vec3 side = normalize(cross(abs(normal.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), normal));
    vec3 up = cross(normal, side);
    float rough = float(tile) * 0.25;
    float square = rough * rough * rough * rough;
    vec3 light = vec3(0.0);
    float weight = 0.0;
    for (int i = 0; i < MANY; i++) {
        vec2 chance = spread_out(i);
        float round = chance.y * 6.283185307;
        float high = tile == 5 ? sqrt(1.0 - chance.x) : sqrt((1.0 - chance.x) / (1.0 + (square - 1.0) * chance.x));
        float wide = sqrt(max(1.0 - high * high, 0.0));
        vec3 way = side * (cos(round) * wide) + up * (sin(round) * wide) + normal * high;
        float much = 1.0;
        if (tile < 5) { way = 2.0 * dot(normal, way) * way - normal; much = dot(normal, way); }
        if (much <= 0.0) continue;
        light += seen(way, tile) * much;
        weight += much;
    }
    painted = vec4(light / max(weight, 0.0001), 1.0);
}
#endif
