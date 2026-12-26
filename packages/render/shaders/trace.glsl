#ifdef IN_FRAGMENT
// rays.blood packs the lights, the copies, the tree over them, and for each mesh its corners, its normals and its tree.
layout(std430, set = 0, binding = 0) readonly buffer World { vec4 rows[]; };
// The pictures of all materials, as they are and as light: one layer for each.
layout(set = 0, binding = 2) uniform texture2DArray pictures;
layout(set = 0, binding = 3) uniform texture2DArray colours;
layout(set = 0, binding = 4) uniform sampler tiled;
layout(set = 0, binding = 5) uniform texture2D panorama;
layout(location = 0) out vec4 light;
// The normal folded into two numbers, the name of the copy, and how far it is: below zero for mirrors and glass.
layout(location = 1) out vec4 guide;
// How many pixels the place moved since the last picture, how far it was then, and how little its light depends on the eye.
layout(location = 2) out vec4 drift;
// The colour of the surface. The light is without it, so that the filter smooths only light.
layout(location = 3) out vec4 surface;

const int SIZES = 1024;
const int COPIES = 1280;
const int COPY = 12;
const int SEEN = 1;
const int DARK = 2;
const int CLEAR = 4;
const int UNLIT = 1;
const int THIN = 2;
const int SHARP = 4;
const int GLASSY = 8;
const int BOTH = 16;
const int BENT = 32;

uint seed;
float random_value() {
    seed ^= seed >> 16;
    seed *= 0x7feb352du;
    seed ^= seed >> 15;
    seed *= 0x846ca68bu;
    seed ^= seed >> 16;
    return float(seed >> 8) * (1.0 / 16777216.0);
}

vec3 hemisphere(vec3 normal) {
    float z = 2.0 * random_value() - 1.0;
    float angle = 6.2831853 * random_value();
    vec3 sphere = vec3(vec2(cos(angle), sin(angle)) * sqrt(max(0.0, 1.0 - z*z)), z);
    return normalize(normal * 1.00001 + sphere);
}

struct Hit { int copy; int triangle; float distance; vec2 bary; };

vec3 to_mesh(int at, vec4 place) { return vec3(dot(rows[at], place), dot(rows[at+1], place), dot(rows[at+2], place)); }
vec3 normal_to_world(int at, vec3 n) { return rows[at].xyz * n.x + rows[at+1].xyz * n.y + rows[at+2].xyz * n.z; }

vec3 unfolded(vec2 f) {
    vec3 n = vec3(f, 1.0 - abs(f.x) - abs(f.y));
    float back = max(-n.z, 0.0);
    n.xy += vec2(n.x >= 0.0 ? -back : back, n.y >= 0.0 ? -back : back);
    return normalize(n);
}

vec3 blend(vec3 a, vec3 b, vec3 c, vec2 bary) { return a * (1.0 - bary.x - bary.y) + b * bary.x + c * bary.y; }

int corners_of(int at, int triangle) { return int(rows[at+5].x) + 3 * triangle; }

vec2 place_on_picture(int at, int normals, vec2 bary) {
    return (rows[normals].zw * (1.0 - bary.x - bary.y) + rows[normals+1].zw * bary.x + rows[normals+2].zw * bary.y) * rows[at+11].xy;
}

// The colour of a corner, see `kept_colour`.
vec4 corner_colour(float kept) {
    uint bits = floatBitsToUint(kept);
    uint colour = (bits & 0x7fffffu) | ((bits >> 8) & 0x800000u);
    return vec4(float(colour & 255u), float((colour >> 8) & 255u), float(colour >> 16), 0.0) / 255.0 + vec4(0.0, 0.0, 0.0, float(((bits >> 23) & 255u) - 64u) / 63.0);
}

vec4 corner_colours(int corners, vec2 bary) {
    return corner_colour(rows[corners].w) * (1.0 - bary.x - bary.y) + corner_colour(rows[corners+1].w) * bary.x + corner_colour(rows[corners+2].w) * bary.y;
}

// The middle of the pixel for a picture that shows its pixels.
vec2 snapped(int at, float layer, vec2 uv) {
    if ((int(rows[at+9].w) & SHARP) == 0) return uv;
    vec2 size = rows[SIZES + int(layer) - 1].xy;
    return (floor(uv * size) + 0.5) / size;
}

// The alpha of a surface with holes is all or nothing.
float cut_out(float alpha, int kind, float least) {
    if (least <= 0.0) return min(alpha, 1.0);
    return alpha < least ? 0.0 : (kind & THIN) != 0 ? min(alpha, 1.0) : 1.0;
}

// How much light a hit keeps back.
float cover(Hit hit) {
    int at = COPIES + COPY * hit.copy;
    float alpha = rows[at+9].x, layer = rows[at+10].x;
    if (layer == 0.0) return min(alpha, 1.0);
    int corners = corners_of(at, hit.triangle);
    vec2 uv = snapped(at, layer, place_on_picture(at, corners + 3 * int(rows[at+5].y), hit.bary));
    alpha *= corner_colours(corners, hit.bary).a * textureLod(sampler2DArray(pictures, tiled), vec3(uv, layer - 1.0), 0.0).a;
    return cut_out(alpha, int(rows[at+9].w), rows[at+11].w);
}

#ifdef HARDWARE_RAYS
layout(set = 0, binding = 6) uniform accelerationStructureEXT world;

Hit cast_ray(vec3 origin, vec3 way, float limit, int mask) {
    if (limit <= 0.0001) return Hit(-1, 0, limit, vec2(0.0));
    rayQueryEXT query;
    rayQueryInitializeEXT(query, world, mask == DARK ? gl_RayFlagsOpaqueEXT | gl_RayFlagsTerminateOnFirstHitEXT : gl_RayFlagsOpaqueEXT, uint(mask), origin, 0.0001, way, limit);
    while (rayQueryProceedEXT(query)) {}
    if (rayQueryGetIntersectionTypeEXT(query, true) == gl_RayQueryCommittedIntersectionNoneEXT) return Hit(-1, 0, limit, vec2(0.0));
    return Hit(rayQueryGetIntersectionInstanceCustomIndexEXT(query, true), rayQueryGetIntersectionPrimitiveIndexEXT(query, true),
               rayQueryGetIntersectionTEXT(query, true), rayQueryGetIntersectionBarycentricsEXT(query, true));
}
#else
bool meets(vec4 low, vec4 high, vec3 origin, vec3 inv, float limit) {
    vec3 a = (low.xyz - origin) * inv;
    vec3 b = (high.xyz - origin) * inv;
    vec3 near = min(a, b), far = max(a, b);
    return max(max(near.x, near.y), max(near.z, 0.0)) <= min(min(far.x, far.y), min(far.z, limit)) * 1.000001;
}

vec3 inverse_way(vec3 way) { return 1.0 / mix(way, vec3(1e-20), lessThan(abs(way), vec3(1e-20))); }

void cast_mesh(int copy, vec3 origin, vec3 way, bool any, inout Hit best) {
    vec4 mesh = rows[COPIES + COPY * copy + 5];
    vec3 inv = inverse_way(way);
    int corners = int(mesh.x);
    int start = corners + 6 * int(mesh.y);
    int end = corners + int(mesh.z);
    int node = start;
    while (node < end) {
        vec4 low = rows[node], high = rows[node+1];
        if (!meets(low, high, origin, inv, best.distance)) { node = start + int(low.w); continue; }
        node += 2;
        int leaf = int(high.w);
        for (int triangle = leaf >> 3; triangle < (leaf >> 3) + (leaf & 7); ++triangle) {
            int at = corners + 3 * triangle;
            vec3 point = rows[at].xyz;
            vec3 edge = rows[at+1].xyz - point, other = rows[at+2].xyz - point;
            vec3 p = cross(way, other);
            float det = dot(edge, p);
            if (det == 0.0) continue;
            vec3 from = origin - point;
            float u = dot(from, p) / det;
            if (u < -0.001 || u > 1.001) continue;
            vec3 q = cross(from, edge);
            float v = dot(way, q) / det;
            float inner = min(u, min(v, 1.0 - u - v));
            if (inner < -0.001) continue;
            // Two triangles share a line, and rounding must not let a ray through between them.
            if (inner < 0.0 && -inner * abs(det) > 0.0000005 * sqrt(dot(from, from) * dot(way, way) * max(dot(edge, edge), dot(other, other)))) continue;
            float distance = dot(other, q) / det;
            if (distance <= 0.0001 || distance >= best.distance) continue;
            best = Hit(copy, triangle, distance, vec2(u, v));
            if (any) return;
        }
    }
}

Hit cast_ray(vec3 origin, vec3 way, float limit, int mask) {
    Hit best = Hit(-1, 0, limit, vec2(0.0));
    vec3 inv = inverse_way(way);
    int start = int(rows[0].x);
    int end = start + int(rows[0].y);
    int node = start;
    while (node < end) {
        vec4 low = rows[node], high = rows[node+1];
        if (!meets(low, high, origin, inv, best.distance)) { node = start + int(low.w); continue; }
        node += 2;
        if (high.w == 0.0) continue;
        int copy = int(high.w) - 1;
        int at = COPIES + COPY * copy;
        if ((int(rows[at+5].w) & mask) == 0) continue;
        cast_mesh(copy, to_mesh(at, vec4(origin, 1.0)), to_mesh(at, vec4(way, 0.0)), mask == DARK, best);
        if (mask == DARK && best.copy >= 0) return best;
    }
    return best;
}
#endif

float visibility(vec3 start, vec3 way, float limit) {
    if (cast_ray(start, way, limit, DARK).copy >= 0) return 0.0;
    float open = 1.0;
    if (rows[3].w == 0.0) return open;
    for (int i = 0; i < 16; ++i) {
        Hit hit = cast_ray(start, way, limit, CLEAR);
        if (hit.copy < 0) break;
        open *= 1.0 - cover(hit);
        if (open <= 0.0) return 0.0;
        start += way * (hit.distance + 0.0002);
        limit -= hit.distance + 0.0002;
    }
    return open;
}

vec2 folded(vec3 n) {
    n /= abs(n.x) + abs(n.y) + abs(n.z);
    vec2 side = vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
    return n.z >= 0.0 ? n.xy : (1.0 - abs(n.yx)) * side;
}

// Less light than this is not worth a ray: most of a smooth surface throws no light of a lamp to the eye.
const float UNSEEN = 0.00002;

// What a surface does with light: the colour of its matt part, the colour of its shine straight from before, and how rough it is.
struct Coat { vec3 matt; vec3 base; float rough; };

vec3 shine_from(vec3 base, float to_half) { return base + (1.0 - base) * pow(clamp(1.0 - to_half, 0.0, 1.0), 5.0); }

// The part of the light from `way` that goes to the eye.
vec3 thrown(Coat coat, vec3 n, vec3 eye, vec3 way) {
    float to_light = dot(n, way);
    if (to_light <= 0.0) return vec3(0.0);
    vec3 half_way = normalize(way + eye);
    vec3 shine = shine_from(coat.base, dot(eye, half_way));
    float mirrors = engine_mirrors(to_light, max(dot(n, eye), 0.0001), max(dot(n, half_way), 0.0), coat.rough * coat.rough);
    return (coat.matt * (1.0 - shine) + shine * (3.141592654 * mirrors)) * to_light;
}

vec3 direct_light(vec3 point, vec3 n, vec3 eye, Coat coat) {
    vec3 light_here = vec3(0.0);
    vec3 sun = rows[2].rgb * thrown(coat, n, eye, rows[1].xyz);
    if (max(sun.r, max(sun.g, sun.b)) > UNSEEN) light_here = sun * (rows[1].w > 0.0 ? visibility(point, rows[1].xyz, 1e20) : 1.0);
    int count = int(rows[0].z);
    if (count == 0) return light_here;
    // Keep one weighted light and trace one shadow ray, even for hundreds of lamps.
    vec3 chosen = vec3(0.0), direction = vec3(0.0);
    float total = 0.0, distance = 0.0, target = 0.0;
    bool shadow = false;
    int tries = min(8, count);
    for (int i = 0; i < tries; ++i) {
        int at = 8 + 3 * (count <= 8 ? i : int(random_value() * float(count)));
        vec4 lamp = rows[at], colour = rows[at+1], cone = rows[at+2];
        vec3 way = lamp.xyz;
        float reach = 1e20, fall = 1.0;
        if (colour.w >= 0.0) {
            way -= point;
            reach = length(way);
            if (reach >= colour.w || reach <= 0.0001) continue;
            way /= reach;
            float ratio = reach / colour.w;
            float fade = 1.0 - ratio * ratio * ratio * ratio;
            fall = fade * fade / max(reach * reach, 0.0001);
            if (dot(-way, cone.xyz) < cone.w) continue;
        }
        vec3 value = colour.rgb * thrown(coat, n, eye, way) * fall;
        float weight = dot(value, vec3(0.2126, 0.7152, 0.0722));
        if (weight <= UNSEEN) continue;
        total += weight;
        if (random_value() * total < weight) {
            chosen = value;
            target = weight;
            direction = way;
            distance = reach;
            shadow = lamp.w > 0.0;
        }
    }
    if (target > 0.0) {
        float open = shadow ? visibility(point, direction, distance) : 1.0;
        light_here += chosen * (open * total / target * float(count) / float(tries));
    }
    return light_here;
}

// A way in which a rough surface mirrors the eye, met as often as the eye sees such small mirrors.
vec3 mirrored(vec3 n, vec3 eye, float rough) {
    vec3 side = normalize(cross(n, abs(n.x) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
    vec3 other = cross(n, side);
    vec3 seen = normalize(vec3(rough * dot(side, eye), rough * dot(other, eye), max(dot(n, eye), 0.0001)));
    float angle = 6.2831853 * random_value();
    float z = (1.0 - random_value()) * (1.0 + seen.z) - seen.z;
    vec3 cap = vec3(vec2(cos(angle), sin(angle)) * sqrt(clamp(1.0 - z * z, 0.0, 1.0)), z) + seen;
    vec3 half_way = normalize(vec3(cap.xy * rough, max(cap.z, 0.000001)));
    return reflect(-eye, side * half_way.x + other * half_way.y + n * half_way.z);
}

// How much of the light on such a way is not kept back by the surface itself.
float freed(float to_light, float to_eye, float rough) {
    float square = rough * rough;
    float light = sqrt(square + (1.0 - square) * to_light * to_light) / to_light;
    float eye = sqrt(square + (1.0 - square) * to_eye * to_eye) / to_eye;
    return (1.0 + eye) / (light + eye);
}

// Matt surfaces have the ambient light already, so only a `clear` way to the sky brings it.
vec3 sky(vec3 way, bool seen, bool clear) {
    if (rows[4].w < 1.5) return engine_sky_light(rows[4].rgb, rows[5].rgb, rows[6].rgb, way, 0.0) + (clear && rows[4].w > 0.0 ? rows[3].rgb : vec3(0.0));
    vec3 light = textureLod(sampler2D(panorama, tiled), engine_panorama_at(way, rows[5].w), 0.0).rgb * rows[6].w;
    // Few rays from a rough surface meet a small sun in the picture. Each of them would be a white dot.
    return seen ? light : min(light, vec3(10.0));
}

// What the pictures of a material say at a hit.
struct Surface { vec3 paint; float alpha; vec3 glow; float rough; float metal; float open; vec3 normal; };

Surface surface_at(int at, int triangle, vec2 bary, vec3 way, vec3 face, vec3 normal, float width) {
    int corners = corners_of(at, triangle);
    int normals = corners + 3 * int(rows[at+5].y);
    vec4 tint = corner_colours(corners, bary);
    vec4 paint = rows[at+3], glow = rows[at+4], layers = rows[at+10], more = rows[at+11];
    Surface found = Surface(paint.rgb * tint.rgb, 1.0, glow.rgb, glow.w, clamp(paint.w, 0.0, 1.0), 1.0, normal);
    int kind = int(rows[at+9].w);
    if ((kind & (THIN | GLASSY)) != 0 || more.w > 0.0) found.alpha = min(rows[at+9].x * tint.a, 1.0);
    if (layers == vec4(0.0)) return found;
    vec2 uv = place_on_picture(at, normals, bary);
    // How the picture runs over the surface, and how much of it the pixel covers.
    vec3 a = rows[corners].xyz, edge = rows[corners+1].xyz - a, other = rows[corners+2].xyz - a;
    vec3 up = cross(edge, other);
    vec2 along = rows[normals+1].zw - rows[normals].zw, across = rows[normals+2].zw - rows[normals].zw;
    vec3 side = cross(other, up) / dot(up, up), rise = cross(up, edge) / dot(up, up);
    vec3 x = normal_to_world(at, side * along.x + rise * across.x) * more.x;
    vec3 y = normal_to_world(at, side * along.y + rise * across.y) * more.y;
    float slant = dot(way, face);
    vec3 far = way - face * slant;
    vec3 near = cross(face, way);
    float size = max(length(near), 0.0001);
    near *= width / size;
    far *= width / (size * max(abs(slant), 0.02));
    if (size < 0.001) { near = normalize(cross(face, abs(face.x) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))) * width; far = cross(face, near); }
    vec2 dx = vec2(dot(x, near), dot(y, near)), dy = vec2(dot(x, far), dot(y, far));
    if (layers.x > 0.0) {
        vec4 texel = textureGrad(sampler2DArray(colours, tiled), vec3(snapped(at, layers.x, uv), layers.x - 1.0), dx, dy);
        found.paint *= texel.rgb;
        if ((kind & THIN) != 0 || more.w > 0.0) found.alpha = cut_out(found.alpha * texel.a, kind, more.w);
    }
    if (layers.z > 0.0) {
        vec3 texel = textureGrad(sampler2DArray(pictures, tiled), vec3(snapped(at, layers.z, uv), layers.z - 1.0), dx, dy).rgb;
        found.open = texel.r;
        found.rough *= texel.g;
        found.metal *= texel.b;
    }
    if (layers.w > 0.0) found.glow *= textureGrad(sampler2DArray(colours, tiled), vec3(snapped(at, layers.w, uv), layers.w - 1.0), dx, dy).rgb;
    float steep = max(dot(x, x), dot(y, y));
    if (layers.y > 0.0 && steep > 0.0) {
        vec4 texel = textureGrad(sampler2DArray(pictures, tiled), vec3(snapped(at, layers.y, uv), layers.y - 1.0), dx, dy);
        vec2 slope = vec2(texel.r * texel.a, texel.g) * 2.0 - 1.0;
        vec3 turn = vec3(slope.x * more.z, -slope.y * more.z, max(sqrt(max(1.0 - dot(slope, slope), 0.0)), 0.001));
        found.normal = normalize(mat3(x * inversesqrt(steep), y * inversesqrt(steep), normal) * turn);
        if (dot(found.normal, way) >= 0.0) found.normal = normal;
    }
    return found;
}

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    float frames = rows[0].w;
    seed = (uint(pixel.x) + 1u) * 73856093u ^ (uint(pixel.y) + 1u) * 19349663u ^ (uint(frames) + 1u) * 83492791u;
    vec2 uv = gl_FragCoord.xy / screen_size.xy;
    vec3 near = screen_place(uv, 1.0);
    bool perspective = screen_occlusion.z < 0.5;
    vec3 view_ray = perspective ? normalize(near) : vec3(0.0, 0.0, -1.0);
    vec3 way = mat3(screen_world) * view_ray;
    vec3 origin = (screen_world * vec4(near, 1.0)).xyz;
    float limit = (rows[7].y - rows[7].x) / -view_ray.z;
    // The width of the ray, and how much wider it gets with each metre.
    vec3 beside = screen_place(uv + vec2(0.0, 1.0 / screen_size.y), 1.0);
    float width = length(beside - near), spread = perspective ? length(normalize(beside) - view_ray) : 0.0;
    vec3 energy = vec3(1.0), result = vec3(0.0);
    bool background = true, met = false;
    int holes = 0;
    // The first choice between two ways: even over the neighbours and over the pictures, so it needs few of them.
    float choice = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))) + mod(frames, 1024.0) * 0.61803399);
    guide = vec4(0.0);
    drift = vec4(0.0);
    surface = vec4(1.0);
    for (int bounce = 0; bounce < 6; ++bounce) {
        Hit hit = cast_ray(origin, way, limit, SEEN);
        if (hit.copy < 0) {
            if (background || rows[4].w > 0.0) result += energy * sky(way, spread < 0.05, background);
            break;
        }
        limit = 1e20;
        int at = COPIES + COPY * hit.copy;
        int corners = corners_of(at, hit.triangle);
        int normals = corners + 3 * int(rows[at+5].y);
        vec3 point = origin + hit.distance * way;
        vec3 a = rows[corners].xyz;
        vec3 face = normalize(normal_to_world(at, cross(rows[corners+2].xyz - a, rows[corners+1].xyz - a)) * rows[at+9].y);
        bool inside = dot(face, way) > 0.0;
        if (inside) face = -face;
        vec3 normal = normal_to_world(at, blend(unfolded(rows[normals].xy), unfolded(rows[normals+1].xy), unfolded(rows[normals+2].xy), hit.bary));
        normal = dot(normal, normal) < 1e-8 ? face : normalize(normal);
        if (dot(face, normal) < 0.0) normal = -normal;
        if (dot(normal, way) >= 0.0) normal = face;
        width += spread * hit.distance;
        Surface here = surface_at(at, hit.triangle, hit.bary, way, face, normal, width);
        normal = here.normal;
        int kind = int(rows[at+9].w);
        bool thin = (kind & THIN) != 0 || rows[at+11].w > 0.0;
        float bias = max(0.0003, 0.000002 * length(point));
        if (thin && (here.alpha < 0.01 || (inside && (kind & BOTH) == 0))) {
            origin = point - face * bias;
            if (++holes < 32) --bounce;
            continue;
        }
        float rough = clamp(here.rough * here.rough, 0.001, 1.0);
        float to_eye = max(-dot(normal, way), 0.0001);
        // After a rough surface a small shine would be met by few rays, so it gets wider.
        Coat coat = Coat(here.paint * (1.0 - here.metal), mix(vec3(0.04), here.paint, here.metal), clamp(max(rough, 0.01 + spread), 0.0, 1.0));
        vec3 shine = engine_shine_of(coat.base, sqrt(rough), to_eye);
        // How often a ray follows the shine and not the matt part.
        float bright = dot(shine, vec3(0.2126, 0.7152, 0.0722)), matt = dot(coat.matt, vec3(0.2126, 0.7152, 0.0722));
        float part = bright / max(bright + matt, 0.0001);
        bool clear = (thin && here.alpha < 0.99) || (kind & GLASSY) != 0;
        if (!met) {
            met = true;
            float far = perspective ? rows[7].x - dot(point - (screen_world * vec4(near, 1.0)).xyz, way) * view_ray.z : dot(point - (screen_world * vec4(near, 1.0)).xyz, way);
            guide = vec4(folded(normal), rows[at+9].z, clear || (here.metal > 0.5 && rough < 0.06) ? -far : far);
            vec4 place = vec4(to_mesh(at, vec4(point, 1.0)), 1.0);
            if ((kind & BENT) != 0) {
                int old = corners + int(rows[at+5].z);
                place.xyz = blend(rows[old].xyz, rows[old+1].xyz, rows[old+2].xyz, hit.bary);
            }
            vec4 before = screen_before * vec4(dot(rows[at+6], place), dot(rows[at+7], place), dot(rows[at+8], place), 1.0);
            if (before.w > 0.0) drift = vec4(gl_FragCoord.xy - (before.xy / before.w * 0.5 + 0.5) * screen_size.xy, perspective ? before.w : far, mix(0.1, 1.0, max(smoothstep(0.1, 0.35, rough), 1.0 - 10.0 * part)));
            if (!clear) surface.rgb = max(coat.matt + shine + here.glow, vec3(0.01));
        }
        if (thin) {
            bool through = choice >= here.alpha;
            choice = random_value();
            if (through) { origin = point - face * bias; continue; }
        }
        if ((kind & UNLIT) != 0) { result += energy * (here.paint + here.glow); break; }
        result += energy * here.glow;
        origin = point + face * bias;
        vec3 eye = -way;
        bool glass = (kind & GLASSY) != 0 && here.alpha < 1.0;
        if (glass) { coat.matt = vec3(0.0); coat.base = vec3(0.04); }
        if (!glass || !inside) result += energy * (rows[3].rgb * coat.matt * here.open + direct_light(origin, normal, eye, coat));
        if (glass) {
            vec3 transmitted = refract(way, normal, inside ? 1.5 : 1.0 / 1.5);
            float fresnel = 0.04 + 0.96 * pow(max(1.0 + dot(way, normal), 0.0), 5.0);
            if (dot(transmitted, transmitted) < 0.5 || choice < fresnel) {
                way = reflect(way, normal);
            } else {
                way = transmitted;
                origin = point - face * bias;
                energy *= mix(vec3(1.0), here.paint, here.alpha);
            }
            choice = random_value();
        } else {
            if (matt > 0.0001) part = clamp(part, 0.1, 0.9); else part = 1.0;
            bool follow = choice < part;
            choice = random_value();
            if (follow) {
                way = mirrored(normal, eye, rough);
                float to_light = dot(normal, way);
                if (to_light <= 0.0) break;
                energy *= shine_from(coat.base, dot(eye, normalize(eye + way))) * freed(to_light, to_eye, rough) / part;
                spread += rough;
            } else {
                background = false;
                spread = max(spread, 0.5);
                way = hemisphere(normal);
                energy *= coat.matt * (1.0 - shine) / (1.0 - part);
            }
            if (max(energy.r, max(energy.g, energy.b)) < 0.0001) break;
            way -= 2.0 * min(dot(way, face), 0.0) * face;
        }
        if (bounce >= 2) {
            float survive = clamp(max(energy.r, max(energy.g, energy.b)), 0.15, 0.95);
            if (random_value() > survive) break;
            energy /= survive;
        }
    }
    light = vec4(min(result / surface.rgb, vec3(65000.0)), 1.0);
}
#endif
