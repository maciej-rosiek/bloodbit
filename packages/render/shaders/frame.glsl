#extension GL_EXT_samplerless_texture_functions : require

// Words that GLSL keeps for itself and Godot's language does not.
#define active active_
#define cast cast_
#define common common_
#define external external_
#define filter filter_
#define fixed fixed_
#define goto goto_
#define half half_
#define input input_
#define inline inline_
#define interface interface_
#define long long_
#define namespace namespace_
#define noinline noinline_
#define output output_
#define partition partition_
#define public public_
#define resource resource_
#define sample sample_
#define short short_
#define sizeof sizeof_
#define smooth smooth_
#define static static_
#define superp superp_
#define template template_
#define this this_
#define typedef typedef_
#define union union_
#define using using_

const float PI = 3.14159265359;
const float TAU = 6.28318530718;
const float E = 2.71828182846;

layout(std140, set = 0, binding = 0) uniform Frame {
    mat4 VIEW_MATRIX;
    mat4 INV_VIEW_MATRIX;
    mat4 PROJECTION_MATRIX;
    mat4 INV_PROJECTION_MATRIX;
    // One for each step of the shadows, and the metres of one pixel in it.
    mat4 engine_sun_views[4];
    vec4 engine_sun_pixels;
    // Towards the sun, as the camera sees it; w: 1 when the sun casts shadows.
    vec4 engine_sun_way;
    // w: how many steps the shadows have.
    vec4 engine_sun_colour;
    vec4 engine_ambient_light;
    vec2 VIEWPORT_SIZE;
    float TIME;
    float engine_shadow_pixel;
    bool IN_SHADOW_PASS;
    bool engine_parallel;
    bool engine_soft_shadow;
    // w: 1 when a tint lies over the world.
    vec4 engine_tint_middle;
    vec4 engine_tint_extent;
    // x: how many lamps, y: how many shadow pictures lie side by side, z: the pixels of one of them.
    vec4 engine_counts;
    vec4 engine_sky_top;
    vec4 engine_sky_middle;
    vec4 engine_sky_ground;
    // Four for each lamp: place and kind; the way to it and the cosine of the rim; colour and reach; the softness, the first shadow picture, the size of its pixels.
    vec4 engine_lamps[256];
    mat4 engine_lamp_views[24];
    // From the world to where it was on the last picture.
    mat4 engine_before;
    // The colour and the density; the height of the ground, how much thinner with each metre, the glow of the sun.
    vec4 engine_fog;
    vec4 engine_fog_shape;
    // The seconds of the scene.
    vec4 engine_moment;
    // Where the picture of the surroundings was taken, and half the size of the room; w: 0 without one, 1 far away, 2 in a room, -1 while it is taken.
    vec4 engine_around_at;
    vec4 engine_around_room;
    // How many rows of copies lie before those of the last picture.
    uvec4 engine_half;
};
layout(set = 0, binding = 1) uniform texture2D engine_shadow_map;
layout(set = 0, binding = 2) uniform samplerShadow engine_shadow_compare;
layout(set = 0, binding = 4) uniform texture2D engine_tint;
layout(set = 0, binding = 5) uniform sampler engine_tint_sampler;
layout(set = 0, binding = 6) uniform texture2D engine_lamp_map;
layout(set = 0, binding = 7) uniform texture2D engine_around;

vec3 engine_around_light(int tile, vec3 way) {
    vec3 place = ENGINE_AROUND_TILES[tile];
    return textureLod(sampler2D(engine_around, engine_tint_sampler), (place.xy + engine_pixel_of(way, place.z)) / ENGINE_AROUND_SIZE, 0.0).rgb;
}

// The surroundings as a surface with this roughness sees them.
vec3 engine_around_seen(vec3 way, float rough) {
    float level = clamp(rough, 0.0, 1.0) * 4.0;
    int tile = int(min(level, 3.0));
    return mix(engine_around_light(tile, way), engine_around_light(tile + 1, way), level - float(tile));
}

// The light that comes from a way: a sky over a ground, and rough surfaces see much of it at once.
vec3 engine_sky_light(vec3 top, vec3 middle, vec3 ground, vec3 way, float rough) {
    float wide = mix(0.02, 1.0, rough);
    vec3 above = mix(middle, top, pow(clamp(way.y, 0.0, 1.0), 0.55) * (1.0 - 0.6 * rough));
    return mix(ground, above, smoothstep(-wide, wide, way.y));
}

// The colour of the fog in a way of the world, and how much of it lies over so many metres from a height.
vec3 engine_fog_colour(vec3 way) {
    vec3 sun = mat3(INV_VIEW_MATRIX) * engine_sun_way.xyz;
    float glow = pow(max(dot(way, sun), 0.0), 12.0) * engine_fog_shape.z;
    return engine_fog.rgb + engine_sun_colour.rgb * glow;
}

float engine_fog_amount(float height, vec3 way, float far) {
    float metres = far;
    float thinner = engine_fog_shape.y;
    if (thinner > 0.0) {
        float rise = way.y * thinner;
        metres = exp(-clamp((height - engine_fog_shape.x) * thinner, -20.0, 60.0)) * (abs(rise * far) < 0.001 ? far : (1.0 - exp(-clamp(rise * far, -20.0, 60.0))) / rise);
    }
    return 1.0 - exp(-engine_fog.w * metres);
}

// The sky stays free above, and goes into the fog at the horizon.
vec3 engine_sky_fog(vec3 sky, vec3 way) {
    if (engine_fog.w <= 0.0) return sky;
    float eye = INV_VIEW_MATRIX[3].y;
    return mix(sky, engine_fog_colour(way), engine_fog_amount(eye, vec3(way.x, 0.0, way.z), 2000.0) * exp(-max(way.y, 0.0) * 9.0));
}
