// AMD FSR 1, the first pass: a larger picture with edges that stay sharp (EASU).
#define FSR_EASU_F 1
layout(set = 0, binding = 0) uniform texture2D picture;
layout(set = 0, binding = 1) uniform sampler smooth_sampler;
layout(set = 0, binding = 2) uniform Target { vec4 target_size; };
AF4 FsrEasuRF(AF2 p) { return textureGather(sampler2D(picture, smooth_sampler), p, 0); }
AF4 FsrEasuGF(AF2 p) { return textureGather(sampler2D(picture, smooth_sampler), p, 1); }
AF4 FsrEasuBF(AF2 p) { return textureGather(sampler2D(picture, smooth_sampler), p, 2); }
