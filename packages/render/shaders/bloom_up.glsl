#ifdef IN_FRAGMENT
// The rim of this size, and over it the softer one that is half as large.
layout(set = 0, binding = 0) uniform texture2D glow;
layout(set = 0, binding = 1) uniform texture2D wider;
layout(set = 0, binding = 2) uniform sampler smooth_sampler;
layout(location = 0) out vec4 painted;

void main() {
    vec2 at = gl_FragCoord.xy / vec2(textureSize(glow, 0));
    vec2 pixel = 1.0 / vec2(textureSize(wider, 0));
    vec3 sum = vec3(0.0);
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) sum += textureLod(sampler2D(wider, smooth_sampler), at + vec2(x, y) * pixel, 0.0).rgb * float((2 - abs(x)) * (2 - abs(y))) / 16.0;
    painted = vec4(mix(texelFetch(glow, ivec2(gl_FragCoord.xy), 0).rgb, sum, 0.35 + 0.6 * screen_bloom.z), 1.0);
}
#endif
