#ifdef IN_FRAGMENT
// Smooths what is still noise, in three rounds with wider and wider steps: `FIRST`, `SOFT`, `WIDE`. The fourth number is the noise that is left.
layout(set = 0, binding = 0) uniform texture2D samples;
layout(set = 0, binding = 1) uniform texture2D guides;
layout(std430, set = 0, binding = 2) readonly buffer World { vec4 rows[]; };
layout(location = 0) out vec4 painted;
#ifndef WIDE
layout(set = 0, binding = 3) uniform texture2D moments;
#endif
#ifdef FIRST
layout(location = 1) out vec4 history;
layout(location = 2) out vec4 old_guide;
const int STEP = 1;
#elif defined(SOFT)
layout(location = 1) out vec2 old_moments;
const int STEP = 2;
#else
layout(set = 0, binding = 3) uniform texture2D surfaces;
const int STEP = 4;
#endif

float brightness(vec3 colour) { return min(dot(colour, vec3(0.2126, 0.7152, 0.0722)), 250.0); }

vec3 unfolded(vec2 f) {
    vec3 n = vec3(f, 1.0 - abs(f.x) - abs(f.y));
    float back = max(-n.z, 0.0);
    n.xy += vec2(n.x >= 0.0 ? -back : back, n.y >= 0.0 ? -back : back);
    return normalize(n);
}

vec4 sample_at(ivec2 at) {
    vec4 one = texelFetch(samples, at, 0);
#ifdef FIRST
    vec2 m = texelFetch(moments, at, 0).rg;
    one.w = max(m.y - m.x * m.x, 0.0) / max(one.w, 1.0);
#endif
    return one;
}

void smooth_light() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    vec4 here = texelFetch(guides, pixel, 0);
#ifdef FIRST
    history = texelFetch(samples, pixel, 0);
    old_guide = here;
#elif defined(SOFT)
    old_moments = texelFetch(moments, pixel, 0).rg;
#endif
    painted = sample_at(pixel);
    if (rows[7].z == 0.0 || here.w == 0.0 || (here.w < 0.0 && STEP > 1)) return;
    ivec2 last = textureSize(samples, 0) - 1;
    float noise = 0.0, parts = 0.0;
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            ivec2 at = clamp(pixel + ivec2(x, y), ivec2(0), last);
            if (texelFetch(guides, at, 0).z != here.z) continue;
            noise += sample_at(at).w;
            parts += 1.0;
        }
    }
    noise = sqrt(noise / parts);
    if (noise < 0.0005) return;
    vec3 normal = unfolded(here.xy);
    float bright = brightness(painted.rgb);
    vec4 sum = painted;
    float total = 1.0;
    for (int y = -2; y <= 2; ++y) {
        for (int x = -2; x <= 2; ++x) {
            if (x == 0 && y == 0) continue;
            ivec2 at = pixel + STEP * ivec2(x, y);
            if (any(lessThan(at, ivec2(0))) || any(greaterThan(at, last))) continue;
            vec4 there = texelFetch(guides, at, 0);
            if (there.z != here.z) continue;
            vec4 one = sample_at(at);
            float gap = (there.w - here.w) / (0.02 * float(STEP) * here.w);
            float w = pow(max(dot(normal, unfolded(there.xy)), 0.0), 64.0) * exp(-abs(brightness(one.rgb) - bright) / (3.0 * noise) - float(x*x + y*y) * 0.3) / (1.0 + gap * gap);
            sum += vec4(one.rgb * w, one.w * w * w);
            total += w;
        }
    }
    painted = vec4(sum.rgb / total, sum.w / (total * total));
}

void main() {
    smooth_light();
#ifdef WIDE
    painted.rgb *= texelFetch(surfaces, ivec2(gl_FragCoord.xy), 0).rgb;
#endif
}
#endif
