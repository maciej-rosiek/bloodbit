layout(location = 0) out vec4 painted;

void main() {
    AU4 sharpness;
    FsrRcasCon(sharpness, 0.2);
    AF3 colour = AF3(0.0);
    FsrRcasF(colour.r, colour.g, colour.b, AU2(gl_FragCoord.xy), sharpness);
    painted = vec4(colour, 1.0);
}
