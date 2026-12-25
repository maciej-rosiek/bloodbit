
#ifdef IN_VERTEX
layout(location = 0) in vec3 given_place;
layout(location = 1) in vec3 given_normal;
layout(location = 2) in vec4 given_colour;
layout(location = 3) in vec2 given_uv;
layout(location = 4) in vec2 given_uv2;
layout(location = 5) in vec4 given_custom;
layout(location = 6) in vec4 row_x;
layout(location = 7) in vec4 row_y;
layout(location = 8) in vec4 row_z;
layout(location = 9) in vec4 instance_colour;
layout(location = 10) in vec4 instance_custom;

layout(location = 0) out vec3 seen_normal;
layout(location = 1) out vec4 seen_colour;
layout(location = 2) out vec4 seen_uvs;
layout(location = 3) out vec3 seen_place;
layout(location = 4) flat out vec4 seen_custom;

void main() {
    VERTEX = given_place;
    NORMAL = given_normal;
    COLOR = given_colour * instance_colour;
    UV = given_uv;
    UV2 = given_uv2;
    CUSTOM0 = given_custom;
    INSTANCE_CUSTOM = instance_custom;
    INSTANCE_ID = gl_InstanceIndex;
    VERTEX_ID = gl_VertexIndex;
    MODEL_MATRIX = transpose(mat4(row_x, row_y, row_z, vec4(0.0, 0.0, 0.0, 1.0)));
    MODELVIEW_MATRIX = VIEW_MATRIX * MODEL_MATRIX;
#ifdef WORLD_COORDS
    VERTEX = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    NORMAL = mat3(MODEL_MATRIX) * NORMAL;
#endif
    POSITION = vec4(0.0);
#ifdef HAS_VERTEX
    look_vertex();
#endif
#ifdef WORLD_COORDS
    VERTEX = (VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    NORMAL = mat3(VIEW_MATRIX) * NORMAL;
#elif !defined(OWN_TRANSFORM)
    VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    NORMAL = mat3(MODELVIEW_MATRIX) * NORMAL;
#endif
    seen_normal = normalize(NORMAL + vec3(0.0, 1e-9, 0.0));
    seen_colour = COLOR;
    seen_uvs = vec4(UV, UV2);
    seen_place = VERTEX;
    seen_custom = INSTANCE_CUSTOM;
    gl_Position = POSITION.w != 0.0 ? POSITION : PROJECTION_MATRIX * vec4(VERTEX, 1.0);
    gl_Position.y = -gl_Position.y;
}
#endif

#ifdef IN_FRAGMENT
layout(location = 0) in vec3 seen_normal;
layout(location = 1) in vec4 seen_colour;
layout(location = 2) in vec4 seen_uvs;
layout(location = 3) in vec3 seen_place;
layout(location = 4) flat in vec4 seen_custom;

#ifndef DEPTH_ONLY
layout(location = 0) out vec4 painted_light;
#ifdef SOLID
// The normal as the camera sees it, and the roughness.
layout(location = 1) out vec4 painted_normal;
#endif
#endif

float engine_shadow_at(vec2 at, float depth) {
    return textureLod(sampler2DShadow(engine_shadow_map, engine_shadow_compare), vec3(at, depth), 0.0);
}

// 1 in the sun, 0 where something stands before it.
float engine_sunlight(vec3 place, vec3 normal) {
    if (engine_sun_way.w < 0.5) return 1.0;
    vec4 world = INV_VIEW_MATRIX * vec4(place + normal * max(engine_sun_colour.w * 1.5, 0.03), 1.0);
    vec4 clip = engine_sun_matrix * world;
    vec2 at = vec2(clip.x * 0.5 + 0.5, 0.5 - clip.y * 0.5);
    if (any(lessThan(at, vec2(0.0))) || any(greaterThan(at, vec2(1.0))) || clip.z >= 1.0 || clip.z <= 0.0) return 1.0;
    if (!engine_soft_shadow) return engine_shadow_at(at, clip.z);
    float reach = engine_shadow_pixel * 0.8;
    float light = engine_shadow_at(at, clip.z) * 2.0;
    light += engine_shadow_at(at + vec2(reach, 0.3 * reach), clip.z);
    light += engine_shadow_at(at + vec2(-0.3 * reach, reach), clip.z);
    light += engine_shadow_at(at + vec2(-reach, -0.3 * reach), clip.z);
    light += engine_shadow_at(at + vec2(0.3 * reach, -reach), clip.z);
    return light / 6.0;
}

vec3 engine_tinted(vec3 colour, vec3 place) {
    if (engine_tint_middle.w < 0.5) return colour;
    vec3 at = ((INV_VIEW_MATRIX * vec4(place, 1.0)).xyz - engine_tint_middle.xyz) / engine_tint_extent.xyz + 0.5;
    if (any(lessThan(at, vec3(0.0))) || any(greaterThan(at, vec3(1.0)))) return colour;
    vec4 paint = textureLod(sampler2D(engine_tint, engine_tint_sampler), at.xz, 0.0);
    return mix(colour, paint.rgb, paint.a);
}

void main() {
    FRONT_FACING = gl_FrontFacing;
    NORMAL = normalize(seen_normal);
#ifdef BOTH_SIDES
    if (!gl_FrontFacing) NORMAL = -NORMAL;
#endif
    COLOR = seen_colour;
    UV = seen_uvs.xy;
    UV2 = seen_uvs.zw;
    VERTEX = seen_place;
    VIEW = engine_parallel ? vec3(0.0, 0.0, 1.0) : -normalize(seen_place);
    INSTANCE_CUSTOM = seen_custom;
    FRAGCOORD = gl_FragCoord;
    SCREEN_UV = gl_FragCoord.xy / VIEWPORT_SIZE;
    take_varyings();
#ifdef HAS_FRAGMENT
    look_fragment();
#endif
#ifdef SCISSOR
    if (ALPHA < ALPHA_SCISSOR_THRESHOLD) discard;
#endif
#ifndef DEPTH_ONLY
#ifdef UNSHADED
    painted_light = vec4(ALBEDO + EMISSION, ALPHA);
#else
    ALBEDO = engine_tinted(ALBEDO, seen_place);
    LIGHT = engine_sun_way.xyz;
    LIGHT_COLOR = engine_sun_colour.rgb * PI;
    ATTENUATION = engine_sunlight(seen_place, normalize(seen_normal));
#ifdef HAS_LIGHT
    look_light();
#else
    DIFFUSE_LIGHT = LIGHT_COLOR * (max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION / PI);
#endif
#ifndef NO_AMBIENT
    DIFFUSE_LIGHT += engine_ambient_light.rgb;
#endif
    painted_light = vec4(ALBEDO * DIFFUSE_LIGHT + SPECULAR_LIGHT + EMISSION, ALPHA);
#endif
#ifdef SOLID
    painted_light.a = 1.0;
    painted_normal = vec4(NORMAL * 0.5 + 0.5, ROUGHNESS);
#endif
#endif
}
#endif
