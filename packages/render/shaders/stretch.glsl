#ifdef IN_FRAGMENT
// The picture as it is (`SAME`), or larger with soft steps between its pixels.
layout(set = 0, binding = 0) uniform texture2D picture;
layout(location = 0) out vec4 painted;

#ifdef SAME
void main() { painted = texelFetch(picture, ivec2(gl_FragCoord.xy), 0); }
#else
layout(set = 0, binding = 1) uniform sampler smooth_sampler;
void main() { painted = textureLod(sampler2D(picture, smooth_sampler), gl_FragCoord.xy / picture_size, 0.0); }
#endif
#endif
