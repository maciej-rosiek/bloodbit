// Flat drawings in pixels from the top left, a picture times a colour.
layout(set = 0, binding = 0) uniform Whole { vec4 size; };
#ifdef IN_VERTEX
layout(location = 0) in vec2 place;
layout(location = 1) in vec2 spot;
layout(location = 2) in vec4 paint;
layout(location = 0) out vec2 uv;
layout(location = 1) out vec4 colour;
void main() {
    uv = spot;
    colour = paint;
    gl_Position = vec4(place.x / size.x * 2.0 - 1.0, 1.0 - place.y / size.y * 2.0, 0.0, 1.0);
}
#endif
#ifdef IN_FRAGMENT
layout(set = 0, binding = 1) uniform texture2D picture;
layout(set = 0, binding = 2) uniform sampler picture_sampler;
layout(location = 0) in vec2 uv;
layout(location = 1) in vec4 colour;
layout(location = 0) out vec4 painted;
void main() { painted = texture(sampler2D(picture, picture_sampler), uv) * colour; }
#endif
