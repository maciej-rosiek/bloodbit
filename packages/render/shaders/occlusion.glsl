#ifdef IN_FRAGMENT
// How much of the sky a place sees between the things around it, at half the size. The method is GTAO
// (Jimenez, Wu, Pesce, Jarabo: Practical Realtime Strategies for Accurate Indirect Occlusion, 2016).
layout(set = 0, binding = 0) uniform texture2D depths;
layout(set = 0, binding = 1) uniform texture2D normals;
layout(location = 0) out vec4 painted;

const float HALF_TURN = 3.14159265;
const int SLICES = 3;
const int STEPS = 5;

vec3 place_at(ivec2 pixel) { return screen_place((vec2(pixel) + 0.5) / screen_size.xy, texelFetch(depths, pixel, 0).r); }

void main() {
    ivec2 last = ivec2(screen_size.xy) - 1;
    ivec2 pixel = min(ivec2(gl_FragCoord.xy) * 2, last);
    float depth = texelFetch(depths, pixel, 0).r;
    if (depth <= 0.0) { painted = vec4(1.0); return; }
    vec3 place = place_at(pixel);
    vec3 normal = normalize(texelFetch(normals, pixel, 0).xyz * 2.0 - 1.0);
    vec3 eye = screen_occlusion.z > 0.5 ? vec3(0.0, 0.0, 1.0) : -normalize(place);
    // How many pixels the radius is here.
    float reach = screen_occlusion.x * screen_projection[0][0] * 0.5 * screen_size.x / (screen_occlusion.z > 0.5 ? 1.0 : max(-place.z, 0.01));
    if (reach < 1.0) { painted = vec4(1.0); return; }
    reach = min(reach, screen_size.y * 0.25);
    // A pattern of 4 x 4 pixels, which the next pass smooths away.
    ivec2 cell = ivec2(gl_FragCoord.xy) & 3;
    float turn = float((((cell.x + cell.y) & 3) << 2) + (cell.x & 3)) / 16.0;
    float push_ = float((cell.y - cell.x) & 3) / 4.0;
    float light = 0.0;
    for (int slice = 0; slice < SLICES; slice++) {
        float angle = (float(slice) + turn) * HALF_TURN / float(SLICES);
        vec2 way = vec2(cos(angle), sin(angle));
        // The picture goes down where the camera goes up.
        vec3 flat_way = vec3(way.x, -way.y, 0.0);
        vec3 along = flat_way - eye * dot(flat_way, eye);
        vec3 axis = normalize(cross(flat_way, eye));
        vec3 bent = normal - axis * dot(normal, axis);
        float bent_length = max(length(bent), 0.0001);
        float tilt = sign(dot(along, bent)) * acos(clamp(dot(bent, eye) / bent_length, -1.0, 1.0));
        vec2 horizon = vec2(-1.0);
        for (int side = 0; side < 2; side++) {
            float highest = cos(tilt + (side == 0 ? -0.5 : 0.5) * HALF_TURN);
            float lowest = highest;
            for (int i = 0; i < STEPS; i++) {
                float part = (float(i) + push_) / float(STEPS);
                ivec2 there = clamp(pixel + ivec2(round(way * (side == 0 ? -1.0 : 1.0) * (part * part * reach + 1.5))), ivec2(0), last);
                vec3 to = place_at(there) - place;
                float away = length(to);
                float fades = clamp(2.0 - 2.0 * away / screen_occlusion.x, 0.0, 1.0);
                highest = max(highest, mix(lowest, dot(to / max(away, 0.0001), eye), fades));
            }
            horizon[side] = highest;
        }
        float a = tilt + max(-acos(horizon.x) - tilt, -0.5 * HALF_TURN);
        float b = tilt + min(acos(horizon.y) - tilt, 0.5 * HALF_TURN);
        light += bent_length * 0.25 * (cos(tilt) * 2.0 + 2.0 * a * sin(tilt) - cos(2.0 * a - tilt) + 2.0 * b * sin(tilt) - cos(2.0 * b - tilt));
    }
    painted = vec4(clamp(light / float(SLICES), 0.0, 1.0));
}
#endif
