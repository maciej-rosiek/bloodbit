#ifdef IN_FRAGMENT
// How each pixel moved since the last picture, as a part of the picture. Where nothing stands, only the camera moves.
#ifdef MANY
#define picture2D texture2DMS
#else
#define picture2D texture2D
#endif
layout(set = 0, binding = 0) uniform picture2D depths;
layout(set = 0, binding = 1) uniform picture2D motions;
layout(location = 0) out vec2 motion;

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    if (texelFetch(depths, pixel, 0).r > 0.0) { motion = texelFetch(motions, pixel, 0).rg; return; }
    vec2 at = gl_FragCoord.xy / screen_size.xy;
    vec4 before = screen_before * vec4(mat3(screen_world) * screen_place(at, 0.5), 0.0);
    motion = before.w > 0.0 ? at - (before.xy / before.w * 0.5 + 0.5) : vec2(0.0);
}
#endif
