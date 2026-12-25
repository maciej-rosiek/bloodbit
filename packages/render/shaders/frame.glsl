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
    mat4 engine_sun_matrix;
    // Towards the sun, as the camera sees it; w: 1 when the sun casts shadows.
    vec4 engine_sun_way;
    // w: the metres of one pixel of the shadow map.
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
};
layout(set = 0, binding = 1) uniform texture2D engine_shadow_map;
layout(set = 0, binding = 2) uniform samplerShadow engine_shadow_compare;
layout(set = 0, binding = 4) uniform texture2D engine_tint;
layout(set = 0, binding = 5) uniform sampler engine_tint_sampler;
