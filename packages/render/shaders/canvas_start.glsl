// What a flat look reads and sets. The names are those of Godot's shading language.
vec2 VERTEX, UV, SCREEN_UV;
vec4 COLOR, FRAGCOORD;
layout(set = 2, binding = 0) uniform Whole { vec4 engine_paper_size; };
layout(set = 2, binding = 1) uniform texture2D engine_picture;
layout(set = 2, binding = 2) uniform sampler engine_picture_sampler;
#define TEXTURE sampler2D(engine_picture, engine_picture_sampler)
#define FIRST_VARYING 2
