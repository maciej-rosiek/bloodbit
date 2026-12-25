#ifdef IN_FRAGMENT
// From light to the colours of a screen, with a table of grades (a volume, or 1 x 1 x 1 for none).
#extension GL_EXT_samplerless_texture_functions : require
layout(set = 0, binding = 0) uniform texture2D light;
layout(set = 0, binding = 1) uniform texture3D grades;
layout(set = 0, binding = 2) uniform sampler smooth_sampler;
layout(set = 0, binding = 3) uniform Changes { vec4 brightness; };
layout(location = 0) out vec4 painted;

void main() {
    vec3 linear = clamp(texelFetch(light, ivec2(gl_FragCoord.xy), 0).rgb * brightness.x, 0.0, 1.0);
    vec3 shown = mix(1.055 * pow(linear, vec3(1.0 / 2.4)) - 0.055, linear * 12.92, lessThan(linear, vec3(0.0031308)));
    if (textureSize(grades, 0).x > 1) shown = textureLod(sampler3D(grades, smooth_sampler), shown, 0.0).rgb;
    painted = vec4(shown, 1.0);
}
#endif
