#ifdef IN_VERTEX
// One triangle over the whole picture.
void main() {
    gl_Position = vec4(float(gl_VertexIndex % 2) * 4.0 - 1.0, 1.0 - float(gl_VertexIndex / 2) * 4.0, 0.0, 1.0);
}
#endif
