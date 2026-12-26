#ifdef IN_FRAGMENT
// The thin shadow where a thing stands on another one: from each pixel a short way to the sun, over the depths of the picture.
layout(set = 0, binding = 0) uniform texture2D depths;
layout(set = 0, binding = 1) uniform texture2D normals;
layout(set = 0, binding = 2) uniform texture2D lights;
layout(location = 0) out vec4 painted;

const int STEPS = 16;

void main() {
    painted = vec4(1.0);
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    float depth = texelFetch(depths, pixel, 0).r;
    if (depth <= 0.0) return;
    vec3 place = screen_place(gl_FragCoord.xy / screen_size.xy, depth);
    vec3 normal = normalize(texelFetch(normals, pixel, 0).xyz * 2.0 - 1.0);
    vec3 way = screen_contact.xyz;
    if (dot(normal, way) <= 0.02) return;
    float metres = screen_contact.w;
    float pixel_size = abs(place.z) * 2.0 / (screen_projection[0][0] * screen_size.x);
    vec3 from = place + normal * max(pixel_size * 1.5, 0.002);
    float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    for (int i = 0; i < STEPS; i++) {
        float part = (float(i) + noise) / float(STEPS);
        vec3 there = from + way * metres * part * part;
        vec4 clip = screen_projection * vec4(there, 1.0);
        vec2 at = clip.xy / clip.w * 0.5 + 0.5;
        if (any(lessThan(at, vec2(0.0))) || any(greaterThanEqual(at, vec2(1.0)))) return;
        float seen = texelFetch(depths, ivec2(at * screen_size.xy), 0).r;
        if (seen <= 0.0) continue;
        float before = screen_place(at, seen).z - there.z;
        if (before > max(pixel_size, 0.001) && before < metres * 0.6) {
            float strength = screen_occlusion.w * (1.0 - part * part) * smoothstep(0.02, 0.2, dot(normal, way));
            painted = vec4(vec3(1.0 - strength * (1.0 - texelFetch(lights, pixel, 0).a)), 1.0);
            return;
        }
    }
}
#endif
