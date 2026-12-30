#version 440
// Wallpaper transition: a nebula wave. Works in screen coordinates, so the wallpaper
// and every glass surface show their own part of the same wave.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float prog;
    float glassy;
    float seed;
    vec2 screen;
    vec2 offset;
    vec2 area;
    vec2 origin;
    vec4 accent;
    vec4 accent2;
};
layout(binding = 1) uniform sampler2D fromTex;
layout(binding = 2) uniform sampler2D toTex;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 17.1; a *= 0.5; }
    return v;
}

void main() {
    vec2 p = offset + qt_TexCoord0 * area;
    vec2 su = p / screen;
    if (prog <= 0.0) { fragColor = texture(fromTex, su) * qt_Opacity; return; }

    vec2 q = (p - origin) / screen.y;
    vec2 far = max(origin, screen - origin) / screen.y;
    float len = length(q);
    float d = len + (fbm(q * 2.3 + seed) - 0.47) * 0.5 + sin(atan(q.y, q.x + 1e-5) * 3.0 + len * 5.0 + seed) * 0.03 * min(1.0, len * 4.0);
    float front = mix(-0.16, length(far) + 0.40, prog);
    float s = front - d;

    float env = smoothstep(0.0, 0.05, prog) * smoothstep(0.0, 0.10, 1.0 - prog);
    float m = smoothstep(-0.02, 0.05, s);
    float edge = exp(-pow(s / 0.05, 2.0)) * env;
    float halo = exp(-abs(s) / 0.15) * env;

    // refraction along the front, while the new picture drifts into place
    vec2 dir = q / max(len, 1e-4);
    vec2 warp = dir * (edge * 0.045 + halo * 0.012) * vec2(screen.y / screen.x, 1.0);
    float settle = 1.0 - prog;
    vec4 a = texture(fromTex, (su - 0.5) * (1.0 - 0.05 * prog) + 0.5 - warp);
    vec4 b = texture(toTex, (su - 0.5) * (1.0 - 0.09 * settle * settle) + 0.5 - warp);
    a.rgb *= 1.0 - 0.45 * halo;
    vec4 col = mix(a, b, m);

    vec3 ac = mix(accent.rgb, accent2.rgb, smoothstep(0.3, 0.7, fbm(q * 3.0 + 7.0 + seed)));
    float wisps = 0.55 + 0.9 * fbm(q * 9.0 - seed);
    col.rgb += ac * (edge * 0.85 * wisps + halo * 0.20) * mix(1.0, 0.8, glassy);

    // stardust behind the front
    if (glassy < 0.5) {
        float band = smoothstep(-0.02, 0.04, s) * exp(-max(s, 0.0) / 0.20) * env;
        if (band > 0.01) {
            vec2 g = p / 9.0;
            float h = hash(floor(g) + seed);
            vec2 c = fract(g) - 0.5 - (vec2(fract(h * 37.0), fract(h * 91.0)) - 0.5) * 0.5;
            float star = step(0.93, h) * exp(-dot(c, c) * mix(60.0, 22.0, fract(h * 53.0)));
            col.rgb += mix(ac, vec3(1.0), 0.6) * star * band * (0.7 + 0.6 * sin(prog * 40.0 + h * 90.0));
        }
    }
    col.rgb = min(max(col.rgb, 0.0), vec3(col.a));
    fragColor = col * qt_Opacity;
}
