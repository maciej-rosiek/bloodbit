#ifdef IN_FRAGMENT
// How bright the picture is, and how much brighter or darker it must be shown. One pixel, which goes slowly from the old number to the new one.
layout(set = 0, binding = 0) uniform texture2D light;
layout(set = 0, binding = 1) uniform texture2D before;
layout(set = 0, binding = 2) uniform sampler smooth_sampler;
layout(location = 0) out vec4 painted;

void main() {
    float sum = 0.0, weights = 0.0;
    for (int y = 0; y < 24; y++) for (int x = 0; x < 32; x++) {
        vec2 at = (vec2(x, y) + 0.5) / vec2(32.0, 24.0);
        float weight = 1.0 - 0.7 * length(at * 2.0 - 1.0) / 1.42;
        float bright = dot(textureLod(sampler2D(light, smooth_sampler), at, 0.0).rgb, vec3(0.2126, 0.7152, 0.0722));
        sum += log(clamp(bright * screen_tone.x, 0.0005, 50.0)) * weight;
        weights += weight;
    }
    float wanted = clamp(log(screen_adapt.x) - sum / weights, log(screen_adapt.y), log(screen_adapt.z));
    float old = texelFetch(before, ivec2(0), 0).r;
    painted = vec4(screen_adapt.w >= 1.0 ? wanted : mix(old, wanted, screen_adapt.w));
}
#endif
