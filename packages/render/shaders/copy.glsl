#ifdef IN_FRAGMENT
#extension GL_EXT_samplerless_texture_functions : require
// The finished picture, as it is.
layout(set = 0, binding = 0) uniform texture2D finished;
layout(location = 0) out vec4 painted;

#ifdef OVER
// The picture is a part of another one.
layout(location = 0) in vec2 over;
#define AT ivec2(over * vec2(textureSize(finished, 0)))
#else
#define AT ivec2(gl_FragCoord.xy)
#endif

void main() { painted = vec4(texelFetch(finished, AT, 0).rgb, 1.0); }
#endif
