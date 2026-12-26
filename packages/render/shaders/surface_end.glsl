
#ifdef IN_VERTEX
layout(location = 0) in vec3 given_place;
layout(location = 1) in vec3 given_normal;
layout(location = 2) in vec4 given_colour;
layout(location = 3) in vec2 given_uv;
layout(location = 4) in vec2 given_uv2;
layout(location = 5) in vec4 given_custom;
layout(location = 6) in uint given_row;
layout(std430, set = 0, binding = 8) readonly buffer EngineRows { vec4 engine_rows[]; };

layout(location = 0) out vec3 seen_normal;
layout(location = 1) out vec4 seen_colour;
layout(location = 2) out vec4 seen_uvs;
layout(location = 3) out vec3 seen_place;
layout(location = 4) flat out vec4 seen_custom;
#ifdef MOTION
layout(location = 5) out vec4 seen_now;
layout(location = 6) out vec4 seen_before;
#endif

mat4 model_at(uint row) { return transpose(mat4(engine_rows[row * 5u], engine_rows[row * 5u + 1u], engine_rows[row * 5u + 2u], vec4(0.0, 0.0, 0.0, 1.0))); }

void main() {
    uint row = given_row & 0x7fffffffu;
    VERTEX = given_place;
    NORMAL = given_normal;
    COLOR = given_colour * engine_rows[row * 5u + 3u];
    UV = given_uv;
    UV2 = given_uv2;
    CUSTOM0 = given_custom;
    INSTANCE_CUSTOM = engine_rows[row * 5u + 4u];
    INSTANCE_ID = gl_InstanceIndex;
    VERTEX_ID = gl_VertexIndex;
    MODEL_MATRIX = model_at(row);
    MODELVIEW_MATRIX = VIEW_MATRIX * MODEL_MATRIX;
    vec3 engine_stretch = max(vec3(dot(MODEL_MATRIX[0], MODEL_MATRIX[0]), dot(MODEL_MATRIX[1], MODEL_MATRIX[1]), dot(MODEL_MATRIX[2], MODEL_MATRIX[2])), vec3(1e-12));
#ifdef WORLD_COORDS
    VERTEX = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    NORMAL = mat3(MODEL_MATRIX) * (NORMAL / engine_stretch);
#endif
    POSITION = vec4(0.0);
#ifdef HAS_VERTEX
    look_vertex();
#endif
#ifdef MOTION
#ifdef STANDS_STILL
    mat4 old_model = MODEL_MATRIX;
#else
    mat4 old_model = given_row == row ? MODEL_MATRIX : model_at(row < engine_half.x ? row + engine_half.x : row - engine_half.x);
#endif
    vec3 moved = ((old_model - MODEL_MATRIX) * vec4(given_place, 1.0)).xyz;
#ifdef WORLD_COORDS
    vec3 old_place = VERTEX + moved;
#elif defined(OWN_TRANSFORM)
    vec3 old_place = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz + moved;
#else
    vec3 old_place = (old_model * vec4(VERTEX, 1.0)).xyz;
#endif
    seen_before = engine_before * vec4(old_place, 1.0);
#endif
#ifdef WORLD_COORDS
    VERTEX = (VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    NORMAL = mat3(VIEW_MATRIX) * NORMAL;
#elif !defined(OWN_TRANSFORM)
    VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    NORMAL = mat3(MODELVIEW_MATRIX) * (NORMAL / engine_stretch);
#endif
    seen_normal = normalize(NORMAL + vec3(0.0, 1e-9, 0.0));
    seen_colour = COLOR;
    seen_uvs = vec4(UV, UV2);
    seen_place = VERTEX;
    seen_custom = INSTANCE_CUSTOM;
    gl_Position = POSITION.w != 0.0 ? POSITION : PROJECTION_MATRIX * vec4(VERTEX, 1.0);
#ifdef MOTION
    seen_now = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
    if (POSITION.w != 0.0) seen_before = seen_now = vec4(0.0, 0.0, 0.0, 1.0);
#endif
    gl_Position.y = -gl_Position.y;
}
#endif

#ifdef IN_FRAGMENT
layout(location = 0) in vec3 seen_normal;
layout(location = 1) in vec4 seen_colour;
layout(location = 2) in vec4 seen_uvs;
layout(location = 3) in vec3 seen_place;
layout(location = 4) flat in vec4 seen_custom;
#ifdef MOTION
layout(location = 5) in vec4 seen_now;
layout(location = 6) in vec4 seen_before;
#endif

#ifndef DEPTH_ONLY
layout(location = 0) out vec4 painted_light;
#ifdef SOLID
// The normal as the camera sees it, and the roughness.
layout(location = 1) out vec4 painted_normal;
#ifdef MOTION
// The way since the last picture, as a part of the picture.
layout(location = 2) out vec2 painted_motion;
#ifdef SAMPLED_LIGHTS
layout(location = 3) out vec4 painted_albedo;
#endif
#endif
#endif
#endif

#ifdef COMPARED_BY_HAND
// The card of the iPhone simulator has no sampler that compares. This gives what the sampler gives elsewhere.
float engine_compared(texture2D map, vec2 at, float depth) {
    ivec2 last = textureSize(map, 0) - 1;
    vec2 place = at * vec2(last + 1) - 0.5;
    ivec2 low = ivec2(floor(place));
    vec2 share = place - vec2(low);
    vec4 depths;
    for (int i = 0; i < 4; i++) depths[i] = texelFetch(map, clamp(low + ivec2(i % 2, i / 2), ivec2(0), last), 0).r;
    vec4 open = step(depths, vec4(depth));
    return mix(mix(open.x, open.y, share.x), mix(open.z, open.w, share.x), share.y);
}
#else
#define engine_compared(map, at, depth) textureLod(sampler2DShadow(map, engine_shadow_compare), vec3(at, depth), 0.0)
#endif

float engine_shadow_at(vec2 at, float depth) { return engine_compared(engine_shadow_map, at, depth); }

float engine_sun_step(int step, vec2 at, float depth) {
    if (depth >= 1.0 || depth <= 0.0) return 1.0;
    vec2 low = vec2(0.0);
    vec2 high = vec2(1.0);
    if (engine_sun_colour.w > 1.5) {
        low = vec2(step % 2, step / 2) * 0.5;
        high = low + 0.5;
        at = low + at * 0.5;
        low += engine_shadow_pixel * 0.5;
        high -= engine_shadow_pixel * 0.5;
    }
    if (!engine_soft_shadow) return engine_shadow_at(clamp(at, low, high), depth);
    float reach = engine_shadow_pixel * 0.8;
    float light = engine_shadow_at(clamp(at, low, high), depth) * 2.0;
    light += engine_shadow_at(clamp(at + vec2(reach, 0.3 * reach), low, high), depth);
    light += engine_shadow_at(clamp(at + vec2(-0.3 * reach, reach), low, high), depth);
    light += engine_shadow_at(clamp(at + vec2(-reach, -0.3 * reach), low, high), depth);
    light += engine_shadow_at(clamp(at + vec2(0.3 * reach, -reach), low, high), depth);
    return light / 6.0;
}

// Where the light falls: the place of the pixel, or the one that a look chose with LIGHT_VERTEX.
vec3 lit_place;
vec3 lit_normal;

// 1 in the sun, 0 where something stands before it.
float engine_sunlight(vec3 place, vec3 normal) {
    if (engine_sun_way.w < 0.5) return 1.0;
    int steps = int(engine_sun_colour.w);
    float light = 1.0;
    float missing = 1.0;
    for (int step = 0; step < steps; step++) {
        vec4 world = INV_VIEW_MATRIX * vec4(place + normal * max(engine_sun_pixels[step] * 1.5, steps > 1 ? 0.01 : 0.03), 1.0);
        vec3 clip = (engine_sun_views[step] * world).xyz;
        float rim = max(abs(clip.x), abs(clip.y));
        if (rim >= 1.0) continue;
        // The rim of a step goes over into the next one, so that no line is seen.
        float share = steps > 1 ? clamp((1.0 - rim) * 10.0, 0.0, 1.0) * missing : 1.0;
        light += share * (engine_sun_step(step, vec2(clip.x * 0.5 + 0.5, 0.5 - clip.y * 0.5), clip.z) - 1.0);
        missing -= share;
        if (missing < 0.01) break;
    }
    return light;
}

vec3 engine_tinted(vec3 colour, vec3 place) {
    if (engine_tint_middle.w < 0.5) return colour;
    vec3 at = ((INV_VIEW_MATRIX * vec4(place, 1.0)).xyz - engine_tint_middle.xyz) / engine_tint_extent.xyz + 0.5;
    if (any(lessThan(at, vec3(0.0))) || any(greaterThan(at, vec3(1.0)))) return colour;
    vec4 paint = textureLod(sampler2D(engine_tint, engine_tint_sampler), at.xz, 0.0);
    return mix(colour, paint.rgb, paint.a);
}

float engine_lamp_at(vec2 at, vec2 low, vec2 high, float depth) {
    return engine_compared(engine_lamp_map, clamp(at, low, high), depth);
}

// 1 where a lamp shines, 0 where something stands before it.
float engine_lamplight(int first, float metres, vec3 lamp, vec3 place, vec3 normal, float away, bool all_ways) {
    vec3 world = (INV_VIEW_MATRIX * vec4(place + normal * max(away * metres * 2.0, 0.004), 1.0)).xyz;
    if (all_ways) {
        vec3 way = world - (INV_VIEW_MATRIX * vec4(lamp, 1.0)).xyz;
        vec3 far = abs(way);
        if (far.x >= far.y && far.x >= far.z) first += way.x > 0.0 ? 0 : 1;
        else if (far.y >= far.z) first += way.y > 0.0 ? 2 : 3;
        else first += way.z > 0.0 ? 4 : 5;
    }
    vec4 clip = engine_lamp_views[first] * vec4(world, 1.0);
    if (clip.w <= 0.0) return 1.0;
    vec3 seen = clip.xyz / clip.w;
    vec2 at = vec2(seen.x * 0.5 + 0.5, 0.5 - seen.y * 0.5);
    if (any(lessThan(at, vec2(0.0))) || any(greaterThan(at, vec2(1.0)))) return 1.0;
    float side = engine_counts.y;
    float pixel = 1.0 / (engine_counts.z * side);
    vec2 low = vec2(first % int(side), first / int(side)) / side;
    vec2 high = low + 1.0 / side - pixel * 0.5;
    at = low + at / side;
    low += pixel * 0.5;
    if (!engine_soft_shadow) return engine_lamp_at(at, low, high, seen.z);
    float light = 0.0;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) light += engine_lamp_at(at + vec2(x, y) * pixel, low, high, seen.z);
    return light / 9.0;
}

float engine_brightest(vec3 colour) { return max(colour.r, max(colour.g, colour.b)); }

// Light in steps with a thin soft rim, and one spot of shine with a hard rim.
void engine_toon() {
    float lit = clamp(dot(NORMAL, LIGHT) * min(ATTENUATION, 1.0), 0.0, 1.0) * TOON;
    float soft = clamp(fwidth(lit), 0.01, 0.5);
    float steps = (floor(lit) + smoothstep(0.0, soft * 1.5, fract(lit)) * step(0.0001, lit)) / TOON;
    vec3 light = LIGHT_COLOR * max(ATTENUATION, 1.0);
    DIFFUSE_LIGHT += light * min(steps, 1.0) * (1.0 - METALLIC * 0.5) / PI;
    float size = mix(0.9995, 0.9, ROUGHNESS);
    float spot = dot(NORMAL, normalize(LIGHT + VIEW));
    SPECULAR_LIGHT += light * (1.0 - ROUGHNESS) * smoothstep(size, size + fwidth(spot) * 1.5 + 0.0005, spot) * step(0.0001, lit) * mix(vec3(0.2), ALBEDO, METALLIC);
}

// The usual light: a matt part, and a shine with the GGX shape.
void engine_light() {
    if (TOON > 0.5) { engine_toon(); return; }
    float to_light = dot(NORMAL, LIGHT);
    if (to_light <= 0.0 || ATTENUATION <= 0.0) return;
    vec3 light = LIGHT_COLOR * (to_light * ATTENUATION);
    vec3 half_way = normalize(LIGHT + VIEW);
    float to_eye = max(dot(NORMAL, VIEW), 0.0001);
    float to_half = max(dot(NORMAL, half_way), 0.0);
    // In the picture of the surroundings a small shine would become a bright dot elsewhere.
    float rough = max(ROUGHNESS * ROUGHNESS, engine_around_at.w < 0.0 ? 0.15 : 0.002);
    vec3 base = mix(vec3(0.16 * SPECULAR * SPECULAR), ALBEDO, METALLIC);
    vec3 shine = base + (1.0 - base) * pow(1.0 - max(dot(VIEW, half_way), 0.0), 5.0);
    vec3 matt = light * (1.0 - shine) * (1.0 - METALLIC) / PI;
    vec3 mirrored = light * engine_mirrors(to_light, to_eye, to_half, rough * rough) * shine;
    if (engine_brightest(SHEEN) > 0.0) {
        // Fluff shines where one looks along it: the shape of Estevez and Kulla, seen as Neubelt does.
        float fluff = 1.0 / max(SHEEN_ROUGHNESS * SHEEN_ROUGHNESS, 0.01);
        float spread = (2.0 + fluff) * pow(max(1.0 - to_half * to_half, 0.0078), fluff * 0.5) / (2.0 * PI);
        matt *= 1.0 - 0.5 * engine_brightest(SHEEN);
        SPECULAR_LIGHT += light * SHEEN * spread / (4.0 * (to_light + to_eye - to_light * to_eye));
    }
    if (CLEARCOAT > 0.0) {
        float coat_to_light = max(dot(engine_flat_normal, LIGHT), 0.0);
        float coat_rough = max(CLEARCOAT_ROUGHNESS * CLEARCOAT_ROUGHNESS, engine_around_at.w < 0.0 ? 0.15 : 0.002);
        float coat = CLEARCOAT * (0.04 + 0.96 * pow(1.0 - max(dot(VIEW, half_way), 0.0), 5.0));
        matt *= 1.0 - coat;
        mirrored *= 1.0 - coat;
        SPECULAR_LIGHT += LIGHT_COLOR * (coat_to_light * ATTENUATION * coat) * engine_mirrors(coat_to_light, max(dot(engine_flat_normal, VIEW), 0.0001), max(dot(engine_flat_normal, half_way), 0.0), coat_rough * coat_rough);
    }
    DIFFUSE_LIGHT += matt;
    SPECULAR_LIGHT += mirrored;
}

void engine_shine() {
#ifdef HAS_LIGHT
    look_light();
#else
    engine_light();
#endif
}

void engine_lamp(int number) {
    vec4 place = engine_lamps[number * 4];
    vec4 way = engine_lamps[number * 4 + 1];
    vec4 colour = engine_lamps[number * 4 + 2];
    vec4 more = engine_lamps[number * 4 + 3];
    LIGHT = way.xyz;
    ATTENUATION = 1.0;
    LIGHT_COLOR = colour.rgb * PI;
    if (place.w > 0.5) {
        vec3 to = place.xyz - lit_place;
        float away = length(to);
        if (away >= colour.w) return;
        LIGHT = to / max(away, 0.0001);
        float rim = 1.0 - pow(away / colour.w, 4.0);
        ATTENUATION = rim * rim / max(away * away, 0.0001);
        if (place.w > 1.5) {
            float cone = clamp((dot(way.xyz, LIGHT) - way.w) * more.x, 0.0, 1.0);
            ATTENUATION *= cone * cone;
        }
        if (ATTENUATION <= 0.0) return;
        if (more.y >= 0.0) ATTENUATION *= engine_lamplight(int(more.y), more.z, place.xyz, lit_place, lit_normal, away, place.w < 1.5);
    }
    engine_shine();
}

vec3 engine_sky_seen(vec3 way, float rough) {
    vec3 world = mat3(INV_VIEW_MATRIX) * way;
    if (engine_around_at.w < 0.5) return engine_sky_light(engine_sky_top.rgb, engine_sky_middle.rgb, engine_sky_ground.rgb, world, rough);
    if (engine_around_at.w > 1.5) {
        // The place on the wall that the surface sees, seen from the middle of the room.
        vec3 from = (INV_VIEW_MATRIX * vec4(lit_place, 1.0)).xyz - engine_around_at.xyz;
        vec3 walls = (engine_around_room.xyz * sign(world) - from) / (world + vec3(equal(world, vec3(0.0))) * 0.0001);
        world = from + world * max(min(walls.x, min(walls.y, walls.z)), 0.0);
    }
    return engine_around_seen(world, rough);
}

// The light from everywhere on a matt surface.
vec3 engine_sky_matt(vec3 normal) { return engine_around_at.w < 0.5 ? engine_sky_seen(normal, 1.0) : engine_around_light(5, mat3(INV_VIEW_MATRIX) * normal); }

// Turns the normal by a picture whose green part points up; the ways of the picture on the surface come from the neighbour pixels.
vec3 engine_bump(vec3 normal, vec3 texel, vec2 at, float much) {
    vec3 across = dFdx(seen_place);
    vec3 up = -dFdy(seen_place);
    vec2 at_across = dFdx(at);
    vec2 at_up = -dFdy(at);
    vec3 side = cross(up, normal);
    vec3 other = cross(normal, across);
    vec3 x = side * at_across.x + other * at_up.x;
    vec3 y = side * at_across.y + other * at_up.y;
    float size = max(dot(x, x), dot(y, y));
    if (size <= 0.0) return normal;
    vec3 turn = texel * 2.0 - 1.0;
    turn = vec3(turn.x * much, -turn.y * much, max(turn.z, 0.001));
    return normalize(mat3(x * inversesqrt(size), y * inversesqrt(size), normal) * turn);
}

// How much fog lies before a place that the camera sees, and its colour.
vec4 engine_fog_before(vec3 place) {
    if (engine_fog.w <= 0.0) return vec4(0.0);
    vec3 from = engine_parallel ? vec3(place.xy, 0.0) : vec3(0.0);
    vec3 way = mat3(INV_VIEW_MATRIX) * (place - from);
    float far = length(way);
    way /= max(far, 0.0001);
    return vec4(engine_fog_colour(way), engine_fog_amount((INV_VIEW_MATRIX * vec4(from, 1.0)).y, way, far));
}

float engine_brightness(vec3 light) { return dot(light, vec3(0.2126, 0.7152, 0.0722)); }

void main() {
    FRONT_FACING = gl_FrontFacing;
    NORMAL = normalize(seen_normal);
    if (!gl_FrontFacing) NORMAL = -NORMAL;
    COLOR = seen_colour;
    UV = seen_uvs.xy;
    UV2 = seen_uvs.zw;
    VERTEX = seen_place;
    VIEW = engine_parallel ? vec3(0.0, 0.0, 1.0) : -normalize(seen_place);
    INSTANCE_CUSTOM = seen_custom;
    FRAGCOORD = gl_FragCoord;
    SCREEN_UV = gl_FragCoord.xy / VIEWPORT_SIZE;
    take_varyings();
#ifdef MOVED_LIGHT
    LIGHT_VERTEX = seen_place;
#endif
    engine_flat_normal = NORMAL;
#ifdef HAS_FRAGMENT
    look_fragment();
#endif
#if defined(BUMPED) && !defined(DEPTH_ONLY)
    NORMAL = engine_bump(NORMAL, NORMAL_MAP, UV, NORMAL_MAP_DEPTH);
#endif
#ifdef SCISSOR
    if (ALPHA < ALPHA_SCISSOR_THRESHOLD) discard;
#endif
#ifdef MOVED_LIGHT
    lit_place = LIGHT_VERTEX;
    lit_normal = NORMAL;
    if (!engine_parallel) VIEW = -normalize(lit_place);
#else
    lit_place = seen_place;
    lit_normal = normalize(seen_normal);
#endif
#ifndef DEPTH_ONLY
    vec3 around = vec3(0.0);
#ifdef UNSHADED
    painted_light = vec4(ALBEDO + EMISSION, ALPHA);
#else
    ALBEDO = engine_tinted(ALBEDO, lit_place);
    LIGHT = engine_sun_way.xyz;
    LIGHT_COLOR = engine_sun_colour.rgb * PI;
    ATTENUATION = engine_sunlight(lit_place, lit_normal);
    engine_shine();
    for (int i = 0; i < int(engine_counts.x); i++) engine_lamp(i);
#ifndef NO_AMBIENT
    vec3 matt = engine_sky_matt(NORMAL) * (AO * (1.0 - METALLIC));
    vec3 shine = engine_sky_seen(reflect(-VIEW, NORMAL), ROUGHNESS) * engine_shine_of(mix(vec3(0.16 * SPECULAR * SPECULAR), ALBEDO, METALLIC), ROUGHNESS, dot(NORMAL, VIEW)) * AO;
    if (TOON > 0.5) shine *= METALLIC;
    if (engine_brightest(SHEEN) > 0.0) shine += SHEEN * engine_sky_matt(NORMAL) * (pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * AO);
    if (CLEARCOAT > 0.0) {
        float coat = CLEARCOAT * (0.04 + 0.96 * pow(1.0 - clamp(dot(engine_flat_normal, VIEW), 0.0, 1.0), 5.0));
        matt *= 1.0 - coat;
        shine = shine * (1.0 - coat) + engine_sky_seen(reflect(-VIEW, engine_flat_normal), CLEARCOAT_ROUGHNESS) * coat * AO;
    }
    around = ALBEDO * matt + shine;
    DIFFUSE_LIGHT += matt;
    SPECULAR_LIGHT += shine;
#endif
    painted_light = vec4(ALBEDO * DIFFUSE_LIGHT + SPECULAR_LIGHT + EMISSION, ALPHA);
#endif
#ifndef NO_FOG
    vec4 fog = engine_fog_before(lit_place);
#ifdef ADDED
    painted_light.rgb *= 1.0 - fog.a;
#elif defined(MULTIPLIED)
    painted_light.rgb = mix(painted_light.rgb, vec3(1.0), fog.a);
#else
    painted_light.rgb = mix(painted_light.rgb, fog.rgb, fog.a);
    around *= 1.0 - fog.a;
#endif
#endif
#ifdef SOLID
    // How much of the light comes from everywhere: dark corners take only from that.
    painted_light.a = clamp(engine_brightness(around) / max(engine_brightness(painted_light.rgb), 0.0001), 0.0, 1.0);
    painted_normal = vec4(NORMAL * 0.5 + 0.5, ROUGHNESS);
#ifdef MOTION
#ifdef SAMPLED_LIGHTS
#ifdef UNSHADED
    painted_albedo = vec4(0.0);
#else
    painted_albedo = vec4(ALBEDO * (1.0 - METALLIC), 1.0);
#ifndef NO_FOG
    painted_albedo.rgb *= 1.0 - fog.a;
#endif
#endif
#endif
    painted_motion = (seen_now.xy / seen_now.w - seen_before.xy / seen_before.w) * 0.5;
#endif
#endif
#endif
}
#endif
