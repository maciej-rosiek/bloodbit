#ifdef IN_FRAGMENT
// One thing that the renderer knows of each pixel, as colours.
layout(set = 0, binding = 0) uniform texture2D known;
layout(location = 0) out vec4 painted;

void main() {
    vec4 value = texelFetch(known, ivec2(gl_FragCoord.xy * screen_size.xy / screen_size.zw), 0);
#ifdef DEPTH
    // Light is near: half as bright each time the way is four times as long.
    float away = value.r > 0.0 ? -screen_place(vec2(0.5), value.r).z : 1e9;
    painted = vec4(vec3(1.0 / (1.0 + sqrt(max(away, 0.0) * 0.1))) * step(1e-9, value.r), 1.0);
#elif defined(NORMAL)
    painted = vec4(value.rgb, 1.0);
#elif defined(MOTION)
    // Red to the right, green down; grey stands still. A full colour is 32 pixels.
    painted = vec4(clamp(value.rg * screen_size.xy / 64.0 + 0.5, 0.0, 1.0), 0.5, 1.0);
#else
    painted = vec4(pow(clamp(value.rgb, 0.0, 1.0), vec3(1.0 / 2.2)), 1.0);
#endif
}
#endif
