#ifdef IN_FRAGMENT
// Half the size, from 13 places, as Jorge Jimenez showed it (Next Generation Post Processing in Call of Duty, 2014).
layout(set = 0, binding = 0) uniform texture2D light;
layout(set = 0, binding = 1) uniform sampler smooth_sampler;
layout(location = 0) out vec4 painted;

vec3 seen(vec2 at) { return textureLod(sampler2D(light, smooth_sampler), at, 0.0).rgb; }

// One very bright pixel alone must not flicker.
vec3 calm(vec3 colour) { return colour / (1.0 + max(colour.r, max(colour.g, colour.b))); }

void main() {
    vec2 pixel = 1.0 / vec2(textureSize(light, 0));
    vec2 at = gl_FragCoord.xy * 2.0 * pixel;
    vec3 inner = vec3(0.0), corners = vec3(0.0);
#ifdef FIRST
    for (int i = 0; i < 4; i++) inner += calm(seen(at + (vec2(i % 2, i / 2) * 2.0 - 1.0) * pixel));
    inner *= 0.25;
    vec3 colour = inner / max(1.0 - max(inner.r, max(inner.g, inner.b)), 0.0001);
    float most = max(colour.r, max(colour.g, colour.b));
    float knee = clamp(most - screen_bloom.y * 0.75, 0.0, screen_bloom.y * 0.5);
    float over = max(knee * knee / max(screen_bloom.y, 0.0001), most - screen_bloom.y);
    painted = vec4(min(colour * over / max(most, 0.0001), 1000.0), 1.0);
#else
    for (int i = 0; i < 4; i++) {
        vec2 way = vec2(i % 2, i / 2) * 2.0 - 1.0;
        inner += seen(at + way * pixel);
        corners += seen(at + way * 2.0 * pixel);
    }
    vec3 cross_ = seen(at + vec2(2.0, 0.0) * pixel) + seen(at - vec2(2.0, 0.0) * pixel) + seen(at + vec2(0.0, 2.0) * pixel) + seen(at - vec2(0.0, 2.0) * pixel);
    painted = vec4(inner * 0.125 + corners * 0.03125 + cross_ * 0.0625 + seen(at) * 0.125, 1.0);
#endif
}
#endif
