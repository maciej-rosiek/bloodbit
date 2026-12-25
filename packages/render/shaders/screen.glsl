#ifdef IN_FRAGMENT
// What every pass over the whole picture can read. The order is that of `Renderer.write_screen`.
layout(std140, set = 0, binding = NUMBERS) uniform Screen {
    // The size of the world's picture and of the finished one, in pixels.
    vec4 screen_size;
    mat4 screen_projection;
    mat4 screen_unproject;
    // From what the camera sees to the world, and from the world to where it was on the last picture.
    mat4 screen_world;
    mat4 screen_before;
    // The brightness, the tone, the length of the blur, the seconds.
    vec4 screen_tone;
    // How much is added, how bright a thing must be, how wide the rim is, and how much the table of colours counts.
    vec4 screen_bloom;
    // The metres, the strength, 1 for a camera without depth.
    vec4 screen_occlusion;
    // How many pixels the camera moved the picture, and 1 when the last large picture is there.
    vec4 screen_shift;
};

#ifdef LARGE
#define picture_size screen_size.zw
#else
#define picture_size screen_size.xy
#endif

// Where a pixel is, as the camera sees it. `at` runs from 0 to 1 over the picture.
vec3 screen_place(vec2 at, float depth) {
    vec4 place = screen_unproject * vec4(at * 2.0 - 1.0, depth, 1.0);
    return place.xyz / place.w;
}
#endif
