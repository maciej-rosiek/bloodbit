#ifdef IN_FRAGMENT
// A large picture from many small ones: the camera moves by a part of a pixel for each, and what the last ones showed comes along with the things.
// The same idea as AMD FSR 2 and Unreal (Brian Karis, High Quality Temporal Supersampling, 2014), in one pass that a browser can do too.
layout(set = 0, binding = 0) uniform texture2D light;
layout(set = 0, binding = 1) uniform texture2D bare;
layout(set = 0, binding = 2) uniform texture2D depths;
layout(set = 0, binding = 3) uniform texture2D motions;
layout(set = 0, binding = 4) uniform texture2D old_light;
layout(set = 0, binding = 5) uniform texture2D old_facts;
layout(set = 0, binding = 6) uniform sampler smooth_sampler;
layout(location = 0) out vec4 painted;
// How far away the thing is, how many samples the pixel has, in how many pictures the thing was missing, and 1 when it moves.
layout(location = 1) out vec4 facts;

const float FAR = 60000.0;
const float MOST_STILL = 48.0;
const float MOST_MOVING = 1.5;
const float STILL_FITS = 0.03;
const float MISSING = 12.0;
const float NEW = 1.5;
const float EVEN = 0.04;

// One very bright sample must not count more than the others.
vec3 calm(vec3 colour) { return colour / (1.0 + max(colour.r, max(colour.g, colour.b))); }
vec3 wild(vec3 colour) { return colour / max(1.0 - max(colour.r, max(colour.g, colour.b)), 0.0001); }

// Brightness and two differences: the colours near a pixel lie closer to an upright box there.
vec3 parted(vec3 c) { return vec3(dot(c, vec3(0.25, 0.5, 0.25)), 0.5 * (c.r - c.b), dot(c, vec3(-0.25, 0.5, -0.25))); }
vec3 joined(vec3 c) { return vec3(c.x + c.y - c.z, c.x + c.z, c.x - c.y - c.z); }

// Catmull-Rom from 9 smooth reads: a moving picture stays sharp.
vec3 kept(vec2 at) {
    vec2 size = screen_size.zw;
    vec2 place = at * size;
    vec2 middle = floor(place - 0.5) + 0.5;
    vec2 f = place - middle;
    vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
    vec2 w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
    vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f));
    vec2 w3 = f * f * (-0.5 + 0.5 * f);
    vec2 w12 = w1 + w2;
    vec2 places[3] = vec2[3]((middle - 1.0) / size, (middle + w2 / w12) / size, (middle + 2.0) / size);
    vec2 weights[3] = vec2[3](w0, w12, w3);
    vec3 sum = vec3(0.0);
    for (int y = 0; y < 3; y++) for (int x = 0; x < 3; x++) sum += textureLod(sampler2D(old_light, smooth_sampler), vec2(places[x].x, places[y].y), 0.0).rgb * weights[x].x * weights[y].y;
    return max(sum, vec3(0.0));
}

void main() {
    vec2 at = gl_FragCoord.xy / screen_size.zw;
    vec2 spot = at * screen_size.xy;
    ivec2 last = ivec2(screen_size.xy) - 1;
    ivec2 middle = ivec2(floor(spot + screen_shift.xy));
    vec2 growth = screen_size.zw / screen_size.xy;

    float nearest = -1.0;
    ivec2 front = middle;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
        ivec2 pixel = clamp(middle + ivec2(x, y), ivec2(0), last);
        vec2 far = abs(vec2(middle + ivec2(x, y)) + 0.5 - screen_shift.xy - spot);
        if (max(far.x, far.y) > 1.0) continue;
        float depth = texelFetch(depths, pixel, 0).r;
        if (depth > nearest) { nearest = depth; front = pixel; }
    }
    vec2 motion = texelFetch(motions, front, 0).rg;
    vec2 before = at - motion;
    float pace = length(motion * screen_size.zw);

    float away = FAR, expected = FAR;
    if (nearest > 0.0) {
        vec3 place = screen_place((vec2(front) + 0.5) / screen_size.xy, nearest);
        away = min(-place.z, FAR);
        expected = screen_occlusion.z > 0.5 ? away : min((screen_before * (screen_world * vec4(place, 1.0))).w, FAR);
    }

    float seen_away = away;

    // How many samples lie there, when the same thing stood there.
    bool inside = all(greaterThanEqual(before, vec2(0.0))) && all(lessThanEqual(before, vec2(1.0)));
    float samples = 0.0, missing = 0.0;
    bool still = pace < 0.05, behind = false;
    if (screen_shift.z > 0.5 && inside) {
        ivec2 corner = still ? ivec2(gl_FragCoord.xy) : ivec2(floor(before * screen_size.zw - 0.5));
        ivec2 end = ivec2(screen_size.zw) - 1;
        vec4 old = vec4(0.0);
        for (int i = 0; i < (still ? 1 : 4); i++) {
            vec4 one = texelFetch(old_facts, clamp(corner + ivec2(i % 2, i / 2), ivec2(0), end), 0);
            samples = max(samples, one.y);
            if (one.x > old.x) old = one;
        }
        missing = old.z;
        behind = old.x < expected * 0.93 - 0.05;
        if (behind && (!still || old.w > 0.5)) { samples = min(samples, NEW); behind = false; } else if (behind) away = old.x;
    }

    float narrow = mix(1.0, growth.x, clamp(samples * 0.5, 0.0, 1.0));
    vec3 sum = vec3(0.0), first = vec3(0.0), second = vec3(0.0), low = vec3(1e9), high = vec3(-1e9);
    float weights = 0.0, own = 0.0, spread = 0.0, clear = 0.0;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
        ivec2 pixel = clamp(middle + ivec2(x, y), ivec2(0), last);
        vec3 seen = texelFetch(light, pixel, 0).rgb;
        vec3 solid = texelFetch(bare, pixel, 0).rgb;
        vec3 one = calm(max(seen, vec3(0.0)));
        vec2 off = vec2(middle + ivec2(x, y)) + 0.5 - screen_shift.xy - spot;
        float square = dot(off, off);
        float weight = exp(-1.8 * square * narrow * narrow);
        float around = exp(-0.8 * square);
        vec3 colour = parted(one);
        sum += colour * weight;
        weights += weight;
        own += exp(-1.6 * square * growth.x * growth.y);
        first += colour * around;
        second += colour * colour * around;
        spread += around;
        low = min(low, colour);
        high = max(high, colour);
        vec3 other = abs(one - calm(max(solid, vec3(0.0))));
        clear = max(clear, max(other.r, max(other.g, other.b)) * around);
    }
    vec3 now = clamp(sum / max(weights, 0.000001), low, high);
    vec3 mean = first / spread;
    vec3 wide = sqrt(max(second / spread - mean * mean, vec3(0.0)));

    // Glass and smoke have no motion of their own, so old pictures of them count less.
    float reacts = clamp(clear * 4.0, 0.0, 1.0);
    vec2 between = fract(motion * screen_size.zw);
    vec2 lost = 4.0 * between * (1.0 - between);
    float moving = max(lost.x, lost.y);
    float most = mix(mix(MOST_STILL, MOST_MOVING, moving), 3.0, reacts);
    samples = min(samples, most);
    vec3 result = now;
    if (samples > 0.0) {
        vec3 old = parted(calm(kept(before)));
        vec3 room = wide * mix(1.5, 0.8, max(moving, reacts)) + 0.002;
        vec3 off = (old - mean) / room;
        float out_ = max(abs(off.x), max(abs(off.y), abs(off.z)));
        vec3 fitting = out_ > 1.0 ? mean + (old - mean) / out_ : old;
        // A thin line that stands still lies between the samples of some pictures. It is gone when it is missing in many of them, one after the other.
        missing = still && (behind || out_ > 1.0) ? missing + 1.0 : 0.0;
        // All colours round it are alike and others than before: a shadow or a light came.
        if (still && !behind && out_ > 1.0 && high.x - low.x < EVEN) missing = MISSING + 1.0;
        if (missing > MISSING) { samples = min(samples, NEW); missing = 0.0; if (behind) away = seen_away; } else if (still) fitting = mix(old, fitting, max(STILL_FITS, reacts));
        result = (fitting * samples + now * own) / max(samples + own, 0.000001);
    }
    painted = vec4(wild(clamp(joined(result), vec3(0.0), vec3(0.9999))), 1.0);
    facts = vec4(away, min(samples + max(own, 0.02), most), missing, still ? 0.0 : 1.0);
}
#endif
