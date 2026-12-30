#version 440
// Scrolling text: slides the finished picture along and fades it out at both ends
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float offset;
    float textW;
    float boxW;
    float fade;
};
layout(binding = 1) uniform sampler2D src;
void main() {
    float x = qt_TexCoord0.x * boxW;
    float e = smoothstep(0.0, fade, x) * smoothstep(0.0, fade, boxW - x);
    fragColor = texture(src, vec2(fract((x + offset) / textW), qt_TexCoord0.y)) * e * qt_Opacity;
}
