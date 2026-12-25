// AMD FSR 1, the second pass: the edges get more contrast (RCAS).
#define FSR_RCAS_F 1
layout(set = 0, binding = 0) uniform texture2D picture;
AF4 FsrRcasLoadF(ASU2 p) { return texelFetch(picture, clamp(p, ivec2(0), textureSize(picture, 0) - 1), 0); }
void FsrRcasInputF(inout AF1 r, inout AF1 g, inout AF1 b) {}
