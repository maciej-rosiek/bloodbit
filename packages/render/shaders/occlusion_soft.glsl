#ifdef IN_FRAGMENT
// The mean of 4 x 4 pixels that lie on the same surface.
layout(set = 0, binding = 0) uniform texture2D dark;
layout(set = 0, binding = 1) uniform texture2D depths;
layout(location = 0) out vec4 painted;

float away(ivec2 pixel) { return -screen_place(vec2(0.5), texelFetch(depths, min(pixel * 2, ivec2(screen_size.xy) - 1), 0).r).z; }

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    ivec2 last = textureSize(dark, 0) - 1;
    float here = away(pixel);
    // What is a slope and not an edge.
    float slope = min(abs(away(pixel + ivec2(1, 0)) - here), abs(away(pixel - ivec2(1, 0)) - here)) + min(abs(away(pixel + ivec2(0, 1)) - here), abs(away(pixel - ivec2(0, 1)) - here));
    float sum = 0.0, weights = 0.0;
    for (int y = -2; y <= 1; y++) for (int x = -2; x <= 1; x++) {
        ivec2 there = clamp(pixel + ivec2(x, y), ivec2(0), last);
        float weight = max(1.0 - abs(away(there) - here) / (slope * 3.0 + here * 0.01 + 0.0001), 0.0) + 0.0001;
        sum += texelFetch(dark, there, 0).r * weight;
        weights += weight;
    }
    painted = vec4(sum / weights);
}
#endif
