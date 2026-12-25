#ifdef IN_FRAGMENT
#extension GL_EXT_samplerless_texture_functions : require
// The depth and the normals of the solid things, one sample of each pixel, and the middle of their light, for looks that read them.
#ifdef MANY
#define picture2D texture2DMS
#define SAMPLES textureSamples(lights)
#else
#define picture2D texture2D
#define SAMPLES 1
#endif
layout(set = 0, binding = 0) uniform picture2D depths;
layout(set = 0, binding = 1) uniform picture2D normals;
layout(set = 0, binding = 2) uniform picture2D lights;
layout(location = 0) out vec4 depth;
layout(location = 1) out vec4 normal;
layout(location = 2) out vec4 light;

void main() {
    ivec2 at = ivec2(gl_FragCoord.xy);
    depth = vec4(texelFetch(depths, at, 0).r);
    normal = texelFetch(normals, at, 0);
    light = vec4(0.0);
    for (int i = 0; i < SAMPLES; i++) light += texelFetch(lights, at, i) / float(SAMPLES);
}
#endif
