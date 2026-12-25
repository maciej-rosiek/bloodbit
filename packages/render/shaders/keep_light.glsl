#ifdef IN_FRAGMENT
layout(set = 0, binding = 0) uniform texture2D choices;
layout(set = 0, binding = 1) uniform texture2D lights;
layout(set = 0, binding = 2) uniform texture2D guides;
layout(std140, set = 0, binding = 3) uniform Lamps { vec4 settings; };
layout(location = 0) out vec4 choice;
layout(location = 1) out vec4 light;
layout(location = 2) out vec4 guide;
void main() {
    ivec2 at = ivec2(gl_FragCoord.xy);
    choice = texelFetch(choices, at, 0);
    light = texelFetch(lights, at, 0);
    guide = texelFetch(guides, at, 0);
    if (settings.w == 0.0 || choice.w <= 0.0) return;
    // Spread only the irradiance. Each pixel keeps its own light choice and age.
    vec3 sum = light.rgb;
    float total = 1.0;
    ivec2 last = textureSize(lights, 0) - 1;
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            if (x == 0 && y == 0) continue;
            ivec2 near = clamp(at + 3 * ivec2(x, y), ivec2(0), last);
            vec3 change = texelFetch(guides, near, 0).xyz - guide.xyz;
            float gap = (texelFetch(choices, near, 0).w - choice.w) / (choice.w * 0.015);
            float weight = max(0.0, 1.0 - 30.0 * dot(change, change)) / (1.0 + gap * gap);
            sum += texelFetch(lights, near, 0).rgb * weight;
            total += weight;
        }
    }
    light.rgb = mix(light.rgb, sum / total, 0.75);
}
#endif
