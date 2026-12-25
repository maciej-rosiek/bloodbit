// What a picture sees of a box, for `sieve.glsl` and `cut.glsl`. They say first where the eyes, the camera that hides and its squares are bound.
struct Eye {
    vec4 sides[4];
    // The sides of one step of the shadows of the sun.
    vec4 step_sides[4];
    // w: 1 when shadows on the ground count.
    vec4 sun;
    vec4 at;
    // The height of the ground, whether there is a step, the metres of a pixel, whether they grow with the way to the eye.
    vec4 more;
    // The metres of a pixel in a shadow picture.
    vec4 pixel;
};

layout(std140, set = 0, binding = EYES_AT) uniform Eyes { Eye eyes[29]; };
// The camera, the squares of the picture and its pixels; from `hide.glsl`.
layout(std140, set = 0, binding = HIDE_AT) uniform Hide { mat4 seen_as; uvec4 size; uvec4 late; };
layout(std430, set = 0, binding = SQUARES_AT) buffer Squares { float squares[]; };

#ifdef LATE
#define VIEW late.x
#define EYE 0u
#else
#define VIEW gl_WorkGroupID.y
#define EYE gl_WorkGroupID.y
#endif

#ifdef SEE
// How far the copy reaches along a direction.
float reach_along(vec3 way, mat3 half_axes, float ball) {
    return ball > 0.0 ? length(way) * ball : dot(abs(way * half_axes), vec3(1.0));
}

bool inside(vec4 side, vec3 middle, mat3 half_axes, float ball) { return dot(side.xyz, middle) + side.w - reach_along(side.xyz, half_axes, ball) <= 0.0; }

bool caught(uint view, vec3 middle, mat3 half_axes, float ball) {
    if (eyes[view].more.y > 0.0) for (int i = 0; i < 4; i++) if (!inside(eyes[view].step_sides[i], middle, half_axes, ball)) return false;
    for (int i = 0; i < 4; i++) {
        vec4 side = eyes[view].sides[i];
        if (inside(side, middle, half_axes, ball)) continue;
        if (eyes[view].sun.w > 0.0) {
            float slide = dot(side.xyz, eyes[view].sun.xyz) / eyes[view].sun.y;
            if (slide > 0.0 && inside(vec4(side.x, side.y - slide, side.z, side.w + slide * eyes[view].more.x), middle, half_axes, ball)) continue;
        }
        return false;
    }
    return true;
}

#ifdef LATE
bool hidden(vec3 middle, mat3 half_axes, float ball) {
    vec2 low = vec2(1.0);
    vec2 high = vec2(-1.0);
    float near = 0.0;
    for (uint i = 0u; i < 8u; i++) {
        vec3 way = vec3((i & 1u) == 0u ? -1.0 : 1.0, (i & 2u) == 0u ? -1.0 : 1.0, (i & 4u) == 0u ? -1.0 : 1.0);
        vec4 corner = seen_as * vec4(middle + (ball > 0.0 ? way * ball : half_axes * way), 1.0);
        if (corner.w <= 0.0001 || corner.z >= corner.w) return false;
        low = min(low, corner.xy / corner.w);
        high = max(high, corner.xy / corner.w);
        near = max(near, corner.z / corner.w);
    }
    uvec2 first = min(uvec2(clamp(low * 0.5 + 0.5, 0.0, 1.0) * vec2(size.zw)) / 8u, size.xy - 1u);
    uvec2 last = min(uvec2(clamp(high * 0.5 + 0.5, 0.0, 1.0) * vec2(size.zw)) / 8u, size.xy - 1u);
    uint start = 0u;
    uint across = size.x;
    if (last.x - first.x > 7u || last.y - first.y > 7u) {
        start = size.x * size.y;
        across = (size.x + 7u) / 8u;
        first /= 8u;
        last /= 8u;
        if (last.x - first.x > 7u || last.y - first.y > 7u) return false;
    }
    for (uint y = first.y; y <= last.y; y++) for (uint x = first.x; x <= last.x; x++) if (squares[start + y * across + x] <= near) return false;
    return true;
}
#endif

// The metres that are too small to see at the nearest point of a ball.
float unseen(uint view, vec3 middle, float ball) {
    float metres = eyes[view].more.w > 0.0 ? eyes[view].more.z * max(distance(middle, eyes[view].at.xyz) - ball, 0.0) : eyes[view].more.z;
    return max(metres, eyes[view].pixel.x);
}
#endif
