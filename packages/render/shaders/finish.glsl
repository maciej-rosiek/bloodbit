#ifdef IN_FRAGMENT
// From light to the colours of a screen, with a table of grades (a volume, or 1 x 1 x 1 for none).
#extension GL_EXT_samplerless_texture_functions : require
layout(set = 0, binding = 0) uniform texture2D light;
layout(set = 0, binding = 1) uniform texture3D grades;
layout(set = 0, binding = 2) uniform sampler smooth_sampler;
layout(set = 0, binding = 3) uniform Changes { vec4 brightness; };
layout(location = 0) out vec4 painted;

// Keeps the colours and only bends what is brighter than the screen: Khronos PBR Neutral, as three.js (MIT) has it.
vec3 neutral(vec3 light) {
    float least = min(light.r, min(light.g, light.b));
    light -= least < 0.08 ? least - 6.25 * least * least : 0.04;
    float most = max(light.r, max(light.g, light.b));
    if (most < 0.76) return light;
    float bent = 1.0 - 0.24 * 0.24 / (most + 0.24 - 0.76);
    light *= bent / most;
    return mix(light, vec3(bent), 1.0 - 1.0 / (0.15 * (most - bent) + 1.0));
}

// The curve that Krzysztof Narkowicz fitted to the look of ACES.
vec3 filmic(vec3 light) { return light * (2.51 * light + 0.03) / (light * (2.43 * light + 0.59) + 0.14); }

void main() {
    vec3 bright = max(texelFetch(light, ivec2(gl_FragCoord.xy), 0).rgb * brightness.x, 0.0);
    if (brightness.y > 1.5) bright = filmic(bright); else if (brightness.y > 0.5) bright = neutral(bright);
    vec3 linear = clamp(bright, 0.0, 1.0);
    vec3 shown = mix(1.055 * pow(linear, vec3(1.0 / 2.4)) - 0.055, linear * 12.92, lessThan(linear, vec3(0.0031308)));
    if (textureSize(grades, 0).x > 1) shown = textureLod(sampler3D(grades, smooth_sampler), shown, 0.0).rgb;
    // A little noise, so that slow changes of light have no steps.
    float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    painted = vec4(shown + (noise - 0.5) / 255.0, 1.0);
}
#endif
