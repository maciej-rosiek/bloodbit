#ifdef IN_FRAGMENT
#extension GL_EXT_samplerless_texture_functions : require
// The finished picture, as it is.
layout(set = 0, binding = 0) uniform texture2D finished;
layout(location = 0) out vec4 painted;

void main() { painted = vec4(texelFetch(finished, ivec2(gl_FragCoord.xy), 0).rgb, 1.0); }
#endif
