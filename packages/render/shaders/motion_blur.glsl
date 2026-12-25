#ifdef IN_FRAGMENT
// Smears what moves along its way, as long as the shutter is open.
layout(set = 0, binding = 0) uniform texture2D light;
layout(set = 0, binding = 1) uniform texture2D motions;
layout(set = 0, binding = 2) uniform sampler smooth_sampler;
layout(location = 0) out vec4 painted;

vec2 pixels_at(vec2 at) { return textureLod(sampler2D(motions, smooth_sampler), at, 0.0).rg * screen_size.xy * screen_tone.z; }

void main() {
    vec2 at = gl_FragCoord.xy / screen_size.xy;
    vec2 own = pixels_at(at);
    // The fastest thing near by smears over this pixel too.
    vec2 fastest = own;
    for (int i = 0; i < 16; i++) {
        float angle = float(i) * 2.399963;
        vec2 near = pixels_at(at + vec2(cos(angle), sin(angle)) * sqrt(float(i) + 0.5) * 8.0 / screen_size.xy);
        if (dot(near, near) > dot(fastest, fastest)) fastest = near;
    }
    float length_of_way = length(fastest);
    vec4 here = textureLod(sampler2D(light, smooth_sampler), at, 0.0);
    if (length_of_way < 0.75) { painted = here; return; }
    if (length_of_way > 64.0) { fastest *= 64.0 / length_of_way; length_of_way = 64.0; }
    float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
    vec3 sum = here.rgb;
    float weights = 1.0;
    for (int i = 0; i < 16; i++) {
        float part = (float(i) + 0.5 + noise) / 16.0 - 0.5;
        vec2 there = at + fastest * part / screen_size.xy;
        float away = abs(part) * length_of_way;
        float reaches = max(length(pixels_at(there)), length(own)) * 0.5 + 0.5;
        float weight = clamp(reaches - away + 1.0, 0.0, 1.0);
        sum += textureLod(sampler2D(light, smooth_sampler), there, 0.0).rgb * weight;
        weights += weight;
    }
    painted = vec4(sum / weights, here.a);
}
#endif
