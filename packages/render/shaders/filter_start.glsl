// What a filter of a game or of a package can use. Its own text gives `vec3 paint(vec2 at)`; `at` runs from 0 to 1 over the picture.
layout(set = 0, binding = 0) uniform texture2D filter_picture;
layout(set = 0, binding = 1) uniform sampler filter_smooth;
layout(std140, set = 0, binding = 2) uniform Values { vec4 filter_values[4]; };
#ifdef DEEP
layout(set = 0, binding = 4) uniform texture2D filter_depth;
layout(set = 0, binding = 5) uniform texture2D filter_normal;
#endif
layout(location = 0) out vec4 painted;

#define size picture_size
#define seconds screen_tone.w

vec3 picture(vec2 at) { return textureLod(sampler2D(filter_picture, filter_smooth), at, 0.0).rgb; }

float value(int number) { return filter_values[number >> 2][number & 3]; }

// The metres to what is there; 1e6 for the sky, and with ray tracing.
float metres(vec2 at) {
#ifdef DEEP
    float depth = texelFetch(filter_depth, clamp(ivec2(at * screen_size.xy), ivec2(0), ivec2(screen_size.xy) - 1), 0).r;
    if (depth > 0.0) return -screen_place(at, depth).z;
#endif
    return 1e6;
}

// The way that a surface looks, as the camera sees it: z 1 is to the camera.
vec3 facing(vec2 at) {
#ifdef DEEP
    return normalize(texelFetch(filter_normal, clamp(ivec2(at * screen_size.xy), ivec2(0), ivec2(screen_size.xy) - 1), 0).rgb * 2.0 - 1.0);
#else
    return vec3(0.0, 0.0, 1.0);
#endif
}

