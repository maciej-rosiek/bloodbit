#ifdef IN_VERTEX
layout(location = 0) in vec2 given_place;
layout(location = 1) in vec2 given_uv;
layout(location = 2) in vec4 given_colour;
layout(location = 0) out vec2 seen_uv;
layout(location = 1) out vec4 seen_colour;
void main() {
    VERTEX = given_place;
    UV = given_uv;
    COLOR = given_colour;
#ifdef HAS_VERTEX
    look_vertex();
#endif
    seen_uv = UV;
    seen_colour = COLOR;
    gl_Position = vec4(VERTEX.x / engine_paper_size.x * 2.0 - 1.0, 1.0 - VERTEX.y / engine_paper_size.y * 2.0, 0.0, 1.0);
}
#endif
#ifdef IN_FRAGMENT
layout(location = 0) in vec2 seen_uv;
layout(location = 1) in vec4 seen_colour;
layout(location = 0) out vec4 painted;
void main() {
    UV = seen_uv;
    COLOR = seen_colour * texture(TEXTURE, UV);
    FRAGCOORD = gl_FragCoord;
    SCREEN_UV = gl_FragCoord.xy / engine_paper_size.xy;
    take_varyings();
#ifdef HAS_FRAGMENT
    look_fragment();
#endif
    painted = COLOR;
}
#endif
