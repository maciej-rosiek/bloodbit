#ifdef IN_FRAGMENT
// The mean of 4 x 4 pixels, where the pass before mixed in many neighbours.
layout(set = 0, binding = 0) uniform texture2D light;
layout(location = 0) out vec4 painted;

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    ivec2 last = textureSize(light, 0) - 1;
    vec4 here = texelFetch(light, pixel, 0);
    vec3 sum = here.rgb * 0.001;
    float weights = 0.001;
    for (int y = -2; y <= 1; y++) for (int x = -2; x <= 1; x++) {
        vec4 there = texelFetch(light, clamp(pixel + ivec2(x, y), ivec2(0), last), 0);
        float weight = there.a;
        sum += there.rgb * weight;
        weights += weight;
    }
    painted = vec4(mix(here.rgb, sum / weights, smoothstep(0.02, 0.25, here.a)), 1.0);
}
#endif
