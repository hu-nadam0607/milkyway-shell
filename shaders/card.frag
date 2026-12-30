#version 440
// Slanted, rounded wallpaper card with parallax and a coloured rim.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float skew;
    float radius;
    float lift;
    float loaded;
    float shift;
    float imgAspect;
    float hover;
    vec2 size;
    vec4 accent;
    vec4 accent2;
};
layout(binding = 1) uniform sampler2D tex;

void main() {
    vec2 p = qt_TexCoord0 * size;
    float bw = size.x - skew;
    float slope = skew / size.y;
    vec2 c = vec2(p.x - skew * (1.0 - qt_TexCoord0.y) - bw * 0.5, p.y - size.y * 0.5);
    vec2 k = abs(c) - vec2(bw, size.y) * 0.5 + radius + 1.0;
    k.x /= sqrt(1.0 + slope * slope);
    float d = length(max(k, 0.0)) + min(max(k.x, k.y), 0.0) - radius;
    float body = 1.0 - smoothstep(-0.6, 0.6, d);

    float r = min(1.0, (size.x / size.y) / imgAspect);
    float u = 0.5 + (qt_TexCoord0.x - 0.5) * r + shift * (1.0 - r) * 0.32;
    float z = mix(1.10, 1.0, lift);
    vec3 img = texture(tex, (vec2(u, qt_TexCoord0.y) - 0.5) / z + 0.5).rgb;
    vec3 grey = vec3(dot(img, vec3(0.3, 0.59, 0.11)));
    float lit = max(lift, hover * 0.6);
    img = mix(mix(grey, img, 0.72), img, lit) * mix(0.50, 1.0, lit);
    vec3 col = mix(accent.rgb * 0.16 + 0.03, img, loaded);

    float bwid = mix(0.7, 1.4, lift);
    float line = 1.0 - smoothstep(bwid - 0.5, bwid + 0.7, abs(d + bwid));
    vec3 lc = mix(accent.rgb, accent2.rgb, qt_TexCoord0.x);
    col = mix(col, mix(vec3(1.0), lc, max(lift, hover)), line * mix(0.14, 1.0, max(lift, hover * 0.8)));
    fragColor = vec4(col, 1.0) * body * qt_Opacity;
}
