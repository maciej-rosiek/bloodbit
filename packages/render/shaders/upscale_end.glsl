layout(location = 0) out vec4 painted;

void main() {
    AU4 a, b, c, d;
    vec2 from = vec2(textureSize(sampler2D(picture, smooth_sampler), 0));
    FsrEasuCon(a, b, c, d, from.x, from.y, from.x, from.y, screen_size.z, screen_size.w);
    AF3 colour = AF3(0.0);
    FsrEasuF(colour, AU2(gl_FragCoord.xy), a, b, c, d);
    painted = vec4(colour, 1.0);
}
