#version 440
// The lock screen coming and going.
// mode 0: the desktop swirls into a black hole, then a shock wave brings up the lock screen
// mode 1: the light of the lock screen gathers in the middle (right password)
// mode 2: the wave tears open and uncovers the live desktop
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float prog;
    float mode;
    float hasShot;
    vec2 area;
    vec4 accent;
    vec4 accent2;
    vec4 veil;    // what the wallpaper is dimmed (or, by day, bleached) with
};
layout(binding = 1) uniform sampler2D wallTex;
layout(binding = 2) uniform sampler2D shotTex;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 17.1; a *= 0.5; } return v; }
vec2 rot(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }
float sq(float x) { return x * x; }

float aspect;
vec2 toUv(vec2 q) { return q / vec2(aspect, 1.0) + 0.5; }
// same dimming as the lock screen at rest
vec3 wall(vec2 q) { return mix(texture(wallTex, clamp(toUv(q), 0.001, 0.999)).rgb, veil.rgb, 0.4); }
// Light over the picture. By day the backdrop is nearly white, so the glow replaces it instead of adding up to plain white
vec3 glow(vec3 c, vec3 add) {
    float s = clamp(max(add.r, max(add.g, add.b)), 0.0, 1.0);
    return c * (1.0 - s * step(0.5, veil.r)) + add;
}
float stars(vec2 q, float dens) {
    vec2 g = q * 90.0; float h = hash(floor(g));
    vec2 c = fract(g) - 0.5 - (vec2(fract(h * 37.0), fract(h * 91.0)) - 0.5) * 0.6;
    return step(1.0 - dens, h) * exp(-dot(c, c) * mix(70.0, 25.0, fract(h * 53.0)));
}

void main() {
    aspect = area.x / area.y;
    vec2 q = (qt_TexCoord0 - 0.5) * vec2(aspect, 1.0);
    float r = length(q);
    vec2 dir = q / max(r, 1e-4);
    float an = atan(q.y, q.x + 1e-6);
    vec3 a1 = accent.rgb, a2 = accent2.rgb;

    if (mode < 0.5) {
        float t = prog;
        float k = smoothstep(0.0, 0.60, t);
        float b = clamp((t - 0.54) / 0.46, 0.0, 1.0);
        float be = 1.0 - pow(1.0 - b, 2.2);

        // background: deep space, lit up by the shock wave
        float R = be * (0.5 * length(vec2(aspect, 1.0)) + 0.35) - 0.05;
        float n = (fbm(dir * 1.7 + r * 1.8 + 4.0) - 0.47) * 0.22 * smoothstep(0.0, 0.25, r);
        float s = R - r - n;
        float on = step(0.0001, b);
        float ring = exp(-sq(s / 0.045)) * on * (1.0 - b * b);
        float halo = exp(-abs(s) / 0.16) * on * (1.0 - b);
        float open = smoothstep(-0.02, 0.10, s) * on;
        float pull = 0.05 * k * (1.0 - be) / (r + 0.22);
        vec3 bg = wall(q + dir * pull - dir * ring * 0.05);
        bg *= mix(0.16, 1.0, max(open, smoothstep(0.92, 1.0, t)));
        bg += (stars(rot(q, k * 0.8) + 3.0, 0.05) * mix(vec3(1.0), a1, 0.4)) * (1.0 - open) * k * 0.9;

        // the desktop shrinks and twists
        float sc = max(pow(1.0 - k, 1.7), 0.0008);
        float tw = k * k * 5.0 / (1.0 + 3.2 * r) + k * 0.5;
        vec2 p = rot(q, tw) / sc;
        p *= 1.0 + k * 0.28 * (fbm(rot(dir, tw) * 1.5 + 2.0) - 0.4);
        vec2 su = toUv(p);
        vec2 e = min(su, 1.0 - su);
        float inside = smoothstep(-0.002, 0.010 + 0.05 * k, min(e.x, e.y)) * (1.0 - smoothstep(0.50, 0.58, t));
        if (t <= 0.0) inside = 1.0;
        float ca = 0.012 * k;
        vec2 cu = clamp(su, 0.0, 1.0);
        vec3 shot = vec3(texture(shotTex, clamp(cu + dir * ca, 0.0, 1.0)).r, texture(shotTex, cu).g, texture(shotTex, clamp(cu - dir * ca, 0.0, 1.0)).b);
        shot = mix(vec3(0.02, 0.025, 0.04), shot, hasShot) * (1.0 - 0.35 * k);
        vec3 col = mix(bg, shot, inside);

        // accretion disc and event horizon
        float life = smoothstep(0.04, 0.30, t) * (1.0 - smoothstep(0.54, 0.66, t));
        float rd = mix(0.62, 0.075, smoothstep(0.0, 0.56, t));
        float sw = 0.35 + 1.1 * fbm(rot(dir, r * 7.0 - t * 13.0) * 2.2 + vec2(r * 5.0 - t * 4.0, 9.0));
        float disk = exp(-sq((r - rd) / (0.030 + rd * 0.22))) * sw * life;
        float hole = (1.0 - smoothstep(rd * 0.55, rd * 0.80, r)) * smoothstep(0.22, 0.44, t) * (1.0 - smoothstep(0.52, 0.57, t));
        col *= 1.0 - 0.96 * hole;
        vec3 dc = mix(a1, a2, 0.5 + 0.5 * sin(an + t * 9.0));
        col += dc * disk * 1.15 + mix(dc, vec3(1.0), 0.65) * exp(-sq((r - rd * 0.82) / 0.006)) * life * 0.9;

        // flash and wave
        float fl = exp(-sq((t - 0.565) / 0.035));
        col += mix(a1, vec3(1.0), 0.75) * exp(-r * r / (0.004 + 0.10 * smoothstep(0.52, 0.62, t))) * fl * 1.3;
        col = glow(col, mix(a2, a1, smoothstep(0.0, 0.8, r)) * (ring * (0.6 + 0.8 * fbm(q * 9.0)) + halo * 0.22));
        float dust = smoothstep(0.0, 0.03, s) * exp(-max(s, 0.0) / 0.22) * on * (1.0 - b);
        col += mix(a1, vec3(1.0), 0.6) * stars(q + 7.0, 0.09) * dust * 1.5;
        fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * qt_Opacity;
        return;
    }

    // shared: light gathering in the middle (L = lens, G = core)
    float t = prog;
    float L = mode < 1.5 ? t * t : 1.0 - smoothstep(0.0, 0.5, t);
    float G = mode < 1.5 ? t * t * t : sq(1.0 - smoothstep(0.0, 0.55, t));
    float R = -0.12;
    float n = 0.0;
    if (mode > 1.5) {
        R = -0.12 + (1.0 - pow(1.0 - t, 1.8)) * (0.5 * length(vec2(aspect, 1.0)) + 0.60);
        n = (fbm(dir * 1.7 + r * 1.8) - 0.47) * 0.42 * smoothstep(0.0, 0.3, r);
    }
    float s = R - r - n;
    float env = mode > 1.5 ? smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.80, 1.0, t)) : 0.0;
    float ring = exp(-sq(s / 0.05)) * env;
    float halo = exp(-abs(s) / 0.15) * env;
    vec2 wq = rot(q, 0.35 * L * exp(-r * 3.0)) + dir * 0.035 * L / (r + 0.25) - dir * ring * 0.05;
    vec3 col = wall(wq) * (1.0 - 0.45 * L * smoothstep(0.1, 0.9, r));
    float a = 1.0;
    if (mode < 1.5) {
        // rings of light running inwards
        float ir = (1.0 - t) * 1.25;
        float w = fbm(rot(dir, r * 4.0 + t * 3.0) * 2.4 + 5.0);
        col = glow(col, mix(a1, a2, w) * exp(-sq((r - ir) / 0.06)) * t * (1.0 - t) * 3.2 * (0.4 + w));
    } else {
        a = 1.0 - smoothstep(-0.02, 0.05, s);
        if (t <= 0.0) a = 1.0;
        col *= a;
    }
    vec3 add = mix(a1, vec3(1.0), 0.7 * exp(-r * r / 0.004)) * exp(-r * r / (0.0015 + 0.022 * G)) * G * 1.25;
    add += mix(a2, a1, smoothstep(0.0, 0.8, r)) * (ring * (0.55 + 0.9 * fbm(q * 9.0)) + halo * 0.22);
    if (mode > 1.5) add += mix(a1, vec3(1.0), 0.6) * stars(q + 7.0, 0.09) * smoothstep(0.0, 0.03, s) * exp(-max(s, 0.0) / 0.24) * env * 1.5;
    float glowA = clamp(max(add.r, max(add.g, add.b)), 0.0, 1.0);
    a = max(a, glowA);
    fragColor = vec4(min(glow(col, add), vec3(a)), a) * qt_Opacity;
}
