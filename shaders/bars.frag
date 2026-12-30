#version 440
// The island's mini visualiser: eight rounded bars in one draw call
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 la;
    vec4 lb;
    vec4 c1;
    vec4 c2;
    vec2 area;
};
void main() {
    vec2 p = qt_TexCoord0 * area;
    int i = int(clamp(floor(p.x / 4.0), 0.0, 7.0));
    float v = i < 4 ? la[i] : lb[i - 4];
    float h = max(2.0, floor(area.y * v + 0.5));
    vec2 q = abs(vec2(p.x - float(i) * 4.0 - 1.5, p.y - area.y * 0.5));
    float r = min(1.5, h * 0.5);
    float d = length(max(q - vec2(1.5 - r, h * 0.5 - r), 0.0)) - r;
    float a = clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
    vec3 c = mix(c1.rgb, c2.rgb, abs(float(i) - 3.5) / 8.0 * 1.6);
    fragColor = vec4(c * a, a);
}
