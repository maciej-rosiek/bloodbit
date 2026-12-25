// How far away the picture is at most, in squares of 8 x 8 pixels (CLOSE), and in squares of 8 x 8 of those (WIDE). Far is 0.
#extension GL_EXT_samplerless_texture_functions : require
#ifdef MANY
#define picture2D texture2DMS
#define SAMPLES textureSamples(depths)
#else
#define picture2D texture2D
#define SAMPLES 1
#endif
layout(set = 0, binding = 0) uniform picture2D depths;
layout(std140, set = 0, binding = 1) uniform Hide { mat4 seen; uvec4 size; };
layout(std430, set = 0, binding = 2) buffer Squares { float squares[]; };
layout(local_size_x = 8, local_size_y = 8) in;

void main() {
    uvec2 at = gl_GlobalInvocationID.xy;
    float far = 1.0;
#ifdef CLOSE
    if (at.x >= size.x || at.y >= size.y) return;
    int samples = SAMPLES;
    for (uint i = 0u; i < 64u; i++) {
        ivec2 pixel = ivec2(min(at * 8u + uvec2(i % 8u, i / 8u), size.zw - 1u));
        for (int k = 0; k < samples; k++) far = min(far, texelFetch(depths, pixel, k).r);
    }
    squares[at.y * size.x + at.x] = far;
#else
    uvec2 wide = (size.xy + 7u) / 8u;
    if (at.x >= wide.x || at.y >= wide.y) return;
    for (uint i = 0u; i < 64u; i++) {
        uvec2 one = min(at * 8u + uvec2(i % 8u, i / 8u), size.xy - 1u);
        far = min(far, squares[one.y * size.x + one.x]);
    }
    squares[size.x * size.y + at.y * wide.x + at.x] = far;
#endif
}
