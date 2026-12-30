#version 440
// Small tilted spiral galaxy: bright core, two arms, a few stars.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float spin;
    float glow;
    float px;      // width of the icon in pixels
    vec4 c1;
    vec4 c2;
    vec4 ink;     // white at night, deep blue by day
};

vec4 galaxy(vec2 p) {
    float ca = cos(-0.42), sa = sin(-0.42);
    p = vec2(ca * p.x - sa * p.y, sa * p.x + ca * p.y);
    vec2 g = vec2(p.x, p.y / 0.62);            // tilted disc
    float r = length(g);
    float an = atan(g.y, g.x) + spin;
    // two logarithmic arms
    float ph = an - 2.55 * log(r + 0.10);
    float arm = pow(0.5 + 0.5 * cos(2.0 * ph), 2.6);
    float env = smoothstep(1.0, 0.62, r) * smoothstep(0.08, 0.30, r);
    float disk = 0.16 * smoothstep(1.0, 0.1, r);
    float core = exp(-r * r / 0.030);
    float bulge = exp(-r * r / 0.10);
    float a = clamp(arm * env * 1.15 + disk + bulge * 0.75 + core, 0.0, 1.0);
    vec3 col = mix(c1.rgb, c2.rgb, smoothstep(0.25, 0.95, r));
    col = mix(col, ink.rgb, clamp(core + bulge * 0.55 + arm * env * (0.18 + 0.45 * glow), 0.0, 1.0));
    return vec4(col * a, a);
}
float star(vec2 p, vec2 c, float s) { vec2 d = p - c; return exp(-dot(d, d) / (s * s)); }

void main() {
    vec2 uv = qt_TexCoord0 * 2.0 - 1.0;
    float e = 2.0 / px / 4.0;
    vec4 c = vec4(0.0);
    for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++) c += galaxy(uv + (vec2(x, y) - 1.5) * e);
    c /= 16.0;
    float st = star(uv, vec2(-0.66, -0.62), 0.075) + 0.8 * star(uv, vec2(0.70, 0.66), 0.065) + 0.6 * star(uv, vec2(0.30, -0.80), 0.05);
    c += vec4(ink.rgb, 1.0) * clamp(st, 0.0, 1.0) * 0.9 * (1.0 - c.a);
    fragColor = c * qt_Opacity;
}
