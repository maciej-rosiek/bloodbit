#ifdef IN_FRAGMENT
// Makes soft what the camera does not look at. Each pixel gathers its neighbours in a spiral, and takes those whose own spot reaches it.
layout(set = 0, binding = 0) uniform texture2D light;
layout(set = 0, binding = 1) uniform texture2D depths;
layout(location = 0) out vec4 painted;

const int SPOTS = 48;

float away(vec2 at) {
    float depth = texelFetch(depths, clamp(ivec2(at * screen_size.xy), ivec2(0), ivec2(screen_size.xy) - 1), 0).r;
    if (depth <= 0.0) return 1e6;
    vec2 place = vec2(screen_unproject[2].z, screen_unproject[2].w) * depth + vec2(screen_unproject[3].z, screen_unproject[3].w);
    return -place.x / place.y;
}

// How many pixels the spot of a place is wide.
float spot(float metres) {
    float out_ = abs(metres - screen_focus.x) - screen_focus.y;
    if (metres < screen_focus.x) out_ *= screen_focus.w;
    return clamp(out_ / max(metres, 0.05), 0.0, 1.0) * screen_focus.z * picture_size.y;
}

void main() {
    vec2 at = gl_FragCoord.xy / picture_size;
    vec4 here = texelFetch(light, ivec2(gl_FragCoord.xy), 0);
    float far = away(at);
    float own = spot(far);
    float widest = screen_focus.z * picture_size.y;
    // A pattern of 4 x 4 pixels, which the next pass smooths away.
    ivec2 cell = ivec2(gl_FragCoord.xy) & 3;
    float turn = float((((cell.x + cell.y) & 3) << 2) + (cell.x & 3)) / 16.0 * 6.2831853;
    float push_ = float((cell.y * 5 + cell.x * 3) & 15) / 16.0;
    vec3 sum = here.rgb;
    float count = 1.0, soft = 0.0;
    for (int i = 0; i < SPOTS; i++) {
        float radius = sqrt((float(i) + push_) / float(SPOTS)) * widest;
        float angle = float(i) * 2.399963 + turn;
        vec2 there = clamp(at + vec2(cos(angle), sin(angle)) * radius / picture_size, vec2(0.0), vec2(1.0));
        float metres = away(there);
        float reaches = spot(metres);
        // What is behind does not run over a sharp thing before it.
        if (metres > far) reaches = min(reaches, own * 2.0);
        float share = smoothstep(radius - 1.0, radius + 1.0, reaches) * clamp(reaches, 0.0, 1.0);
        sum += mix(sum / count, texelFetch(light, min(ivec2(there * picture_size), ivec2(picture_size) - 1), 0).rgb, share);
        count += 1.0;
        soft += share;
    }
    painted = vec4(sum / count, soft / float(SPOTS));
}
#endif
