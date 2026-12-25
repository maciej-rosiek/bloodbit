#ifdef IN_FRAGMENT
// Keeps the large picture for the next one.
layout(set = 0, binding = 0) uniform texture2D light;
layout(set = 0, binding = 1) uniform texture2D facts;
layout(location = 0) out vec4 kept_light;
layout(location = 1) out vec4 kept_facts;

void main() {
    kept_light = texelFetch(light, ivec2(gl_FragCoord.xy), 0);
    kept_facts = texelFetch(facts, ivec2(gl_FragCoord.xy), 0);
}
#endif
