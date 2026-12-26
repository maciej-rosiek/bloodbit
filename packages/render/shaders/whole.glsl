#ifdef IN_VERTEX
#ifdef OVER
layout(location = 0) out vec2 over;
#endif
// One triangle over the whole picture.
void main() {
    gl_Position = vec4(float(gl_VertexIndex % 2) * 4.0 - 1.0, 1.0 - float(gl_VertexIndex / 2) * 4.0, 0.0, 1.0);
#ifdef OVER
    over = gl_Position.xy * vec2(0.5, -0.5) + 0.5;
#endif
}
#endif
