layout(set = 0, binding = 0) uniform texture2D from;
layout(set = 0, binding = 1) uniform sampler tiled;
layout(std140, set = 0, binding = 2) uniform Numbers { vec4 size; };
layout(location = 0) out vec4 painted;

// One mip level of a picture in the size of the others: the mean of sixteen places in each pixel.
void main() {
    vec2 step = vec2(textureSize(from, 0)) / size.x;
    float level = max(log2(max(step.x, step.y) * 0.25), 0.0);
    vec4 sum = vec4(0.0);
    for (int y = 0; y < 4; ++y) {
        for (int x = 0; x < 4; ++x) {
            vec2 part = step.x > 1.0 || step.y > 1.0 ? (vec2(x, y) + 0.5) * 0.25 : vec2(0.5);
            sum += textureLod(sampler2D(from, tiled), (floor(gl_FragCoord.xy) + part) / size.x, level);
        }
    }
    painted = sum / 16.0;
}
