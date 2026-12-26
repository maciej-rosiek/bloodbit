// What a look reads and sets. The names are those of Godot's shading language.
vec3 VERTEX, NORMAL, TANGENT = vec3(1.0, 0.0, 0.0), BINORMAL = vec3(0.0, 0.0, 1.0), VIEW;
vec4 COLOR, CUSTOM0, INSTANCE_CUSTOM, POSITION, FRAGCOORD;
vec2 UV, UV2, SCREEN_UV, POINT_COORD;
mat4 MODEL_MATRIX, MODELVIEW_MATRIX;
int INSTANCE_ID, VERTEX_ID;
bool FRONT_FACING;
vec3 ALBEDO = vec3(1.0), EMISSION = vec3(0.0), LIGHT, LIGHT_COLOR, DIFFUSE_LIGHT = vec3(0.0), SPECULAR_LIGHT = vec3(0.0);
vec3 NORMAL_MAP = vec3(0.5, 0.5, 1.0);
float ALPHA = 1.0, NORMAL_MAP_DEPTH = 1.0, AO = 1.0, ROUGHNESS = 1.0, SPECULAR = 0.5, METALLIC = 0.0, ATTENUATION = 1.0, ALPHA_SCISSOR_THRESHOLD = 0.0;
// Lacquer over the surface, the fluff of cloth, and in how many steps a drawn figure gets its light (0 for the usual light).
float CLEARCOAT = 0.0, CLEARCOAT_ROUGHNESS = 0.05, SHEEN_ROUGHNESS = 0.4, TOON = 0.0;
vec3 SHEEN = vec3(0.0);
vec3 engine_flat_normal;

#ifdef IN_FRAGMENT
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

// 1 where the sun shines on the air at a place of the world, 0 in a shadow.
float engine_sun_in_air(vec3 world) {
    if (engine_sun_way.w < 0.5) return 1.0;
    for (int step = 0; step < int(engine_sun_colour.w); step++) {
        vec3 clip = (engine_sun_views[step] * vec4(world, 1.0)).xyz;
        if (max(abs(clip.x), abs(clip.y)) > 0.97) continue;
        if (clip.z >= 1.0 || clip.z <= 0.0) return 1.0;
        vec2 at = vec2(clip.x * 0.5 + 0.5, 0.5 - clip.y * 0.5);
        if (engine_sun_colour.w > 1.5) at = (vec2(step % 2, step / 2) + at) * 0.5;
        return engine_compared(engine_shadow_map, at, clip.z);
    }
    return 1.0;
}
#endif

#ifdef MOVED_LIGHT
vec3 LIGHT_VERTEX;
#endif
#ifdef IN_VERTEX
#define fwidth(x) (x)
#define dFdx(x) (x)
#define dFdy(x) (x)
#endif
#ifdef MOTION
#define FIRST_VARYING 7
#else
#define FIRST_VARYING 5
#endif

