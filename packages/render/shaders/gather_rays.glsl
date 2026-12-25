#ifdef IN_FRAGMENT
// Adds the rays of this picture to those of the pictures before, at the place where each thing was.
layout(set = 0, binding = 0) uniform texture2D samples;
layout(set = 0, binding = 1) uniform texture2D guides;
layout(set = 0, binding = 2) uniform texture2D drifts;
layout(set = 0, binding = 3) uniform texture2D old_light;
layout(set = 0, binding = 4) uniform texture2D old_guides;
layout(set = 0, binding = 5) uniform texture2D old_moments;
layout(std430, set = 0, binding = 6) readonly buffer World { vec4 rows[]; };
// The light, and how many pictures are in it.
layout(location = 0) out vec4 light;
// The mean brightness and the mean of its square.
layout(location = 1) out vec2 moments;

float brightness(vec3 colour) { return min(dot(colour, vec3(0.2126, 0.7152, 0.0722)), 250.0); }

vec3 unfolded(vec2 f) {
    vec3 n = vec3(f, 1.0 - abs(f.x) - abs(f.y));
    float back = max(-n.z, 0.0);
    n.xy += vec2(n.x >= 0.0 ? -back : back, n.y >= 0.0 ? -back : back);
    return normalize(n);
}

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    ivec2 last = textureSize(samples, 0) - 1;
    vec4 here = texelFetch(guides, pixel, 0);
    vec3 now = texelFetch(samples, pixel, 0).rgb;
    float bright = brightness(now);
    light = vec4(now, 1.0);
    moments = vec2(bright, bright * bright);
    if (rows[7].z == 0.0 || here.w == 0.0) return;
    if (rows[7].w > 0.0) {
        vec4 old = texelFetch(old_light, pixel, 0);
        float age = min(old.w + 1.0, 512.0);
        light = vec4(mix(old.rgb, now, 1.0 / age), age);
        moments = mix(texelFetch(old_moments, pixel, 0).rg, moments, 1.0 / age);
        return;
    }
    vec3 mean = vec3(0.0), square = vec3(0.0);
    vec2 around = vec2(0.0);
    float count = 0.0;
    for (int y = -2; y <= 2; ++y) {
        for (int x = -2; x <= 2; ++x) {
            ivec2 at = clamp(pixel + ivec2(x, y), ivec2(0), last);
            if (texelFetch(guides, at, 0).z != here.z) continue;
            vec3 one = texelFetch(samples, at, 0).rgb;
            float b = brightness(one);
            mean += one;
            square += one * one;
            around += vec2(b, b * b);
            count += 1.0;
        }
    }
    mean /= count;
    vec3 spread = sqrt(max(square / count - mean * mean, 0.0));
    around /= count;
    moments = around;
    vec4 drift = texelFetch(drifts, pixel, 0);
    if (rows[7].w < 0.0 || drift.w == 0.0) return;
    vec2 moved = mix(drift.xy, vec2(0.0), lessThan(abs(drift.xy), vec2(0.01)));
    vec2 from = gl_FragCoord.xy - 0.5 - moved;
    ivec2 base = ivec2(floor(from));
    vec2 part = from - vec2(base);
    vec3 normal = unfolded(here.xy);
    vec4 old = vec4(0.0);
    vec2 old_square = vec2(0.0);
    float total = 0.0;
    for (int i = 0; i < 4; ++i) {
        ivec2 step = ivec2(i & 1, i >> 1);
        ivec2 at = base + step;
        if (any(lessThan(at, ivec2(0))) || any(greaterThan(at, last))) continue;
        vec4 there = texelFetch(old_guides, at, 0);
        if (there.z != here.z || there.w * here.w <= 0.0 || abs(abs(there.w) - drift.z) > 0.03 * drift.z || dot(unfolded(there.xy), normal) < 0.8) continue;
        float w = (step.x == 1 ? part.x : 1.0 - part.x) * (step.y == 1 ? part.y : 1.0 - part.y);
        old += texelFetch(old_light, at, 0) * w;
        old_square += texelFetch(old_moments, at, 0).rg * w;
        total += w;
    }
    if (total < 0.01) return;
    old /= total;
    old_square /= total;
    bool mirror = here.w < 0.0;
    bool quiet = rows[2].w > 0.0 && !mirror;
    // The light itself may have changed, so what the pictures before say must be near what the rays say now.
    if (!quiet) old.rgb = clamp(old.rgb, mean - 0.5 * spread, mean + 0.5 * spread);
    // Shine moves over a surface when the camera moves.
    else if (drift.w < 1.0) old.rgb = clamp(old.rgb, mean - 4.0 * drift.w * spread, mean + 4.0 * drift.w * spread);
    float age = min(old.w + 1.0, quiet ? 64.0 * drift.w : mirror ? 8.0 : 10.0);
    light = vec4(mix(old.rgb, now, 1.0 / age), age);
    moments = age < 4.0 ? around : mix(old_square, vec2(bright, bright * bright), 1.0 / age);
}
#endif
