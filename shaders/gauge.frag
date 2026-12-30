#version 440
// Orbital gauge: one to three nested orbits, each with a planet marking the value, and a faint
// nebula in the middle. With tail > 0 a comet tail follows the planet instead of an arc (the clock). Used by Dashboard and Performance.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float p1;      // 0..1, negative = no such orbit
    float p2;
    float p3;
    float spin;
    float px;      // size of the item in pixels
    float tail;    // length of the comet tail in turns, 0 = arc from the top
    vec4 c1;
    vec4 c2;
    vec4 ink;
};
const float TAU = 6.2831853;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void over(inout vec4 dst, vec3 c, float a) { a = clamp(a, 0.0, 1.0); dst = vec4(c * a, a) + dst * (1.0 - a); }

void orbit(inout vec4 col, vec2 p, float r, float turn, float ro, float v, float w, float size) {
    if (v < 0.0) return;
    float ring = abs(r - ro);
    over(col, ink.rgb, 0.13 * smoothstep(w + 0.6, w - 0.6, ring));
    float k = tail > 0.0 ? 1.0 - fract(v - turn + 1.0) / tail : turn / max(v, 0.001);
    float done = tail > 0.0 ? smoothstep(0.0, 0.35, k) : step(turn, v);
    if (tail <= 0.0) done *= smoothstep(0.0, max(0.001, min(0.3, v * 0.7)), turn);      // rises out of nothing at the top
    k = clamp(k, 0.0, 1.0);
    over(col, mix(c1.rgb, c2.rgb, k), done * ((0.25 + 0.7 * k) * smoothstep(w + 0.6, w - 0.6, ring) + 0.18 * exp(-ring * ring / 14.0)));
    vec2 pl = ro * vec2(sin(v * TAU), -cos(v * TAU));
    float d = length(p - pl);
    over(col, c2.rgb, 0.5 * exp(-d * d / (size * size * 1.3)));
    over(col, mix(vec3(1.0), c2.rgb, clamp(length(p - pl - size * 0.22) / (size * 1.7), 0.0, 1.0)), smoothstep(size + 0.5, size - 0.5, d));
}

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * px;
    float R = px * 0.5, r = length(p), turn = fract(atan(p.x, -p.y) / TAU + 1.0);
    vec4 col = vec4(0.0);
    float arm = 0.5 + 0.5 * cos(2.0 * (atan(p.y, p.x) - spin) - 5.0 * log(max(r, 1.0) / R));
    float disk = smoothstep(R * 0.92, R * 0.5, r) * smoothstep(R * 0.12, R * 0.62, r);
    over(col, mix(c1.rgb, c2.rgb, r / R), 0.34 * arm * arm * disk);
    float cs = cos(-spin), sn = sin(-spin);
    vec2 g = vec2(cs * p.x - sn * p.y, sn * p.x + cs * p.y) / 8.0, cell = floor(g);
    vec2 sp = fract(g) - 0.3 - 0.4 * vec2(hash(cell + 7.0), hash(cell + 13.0));
    over(col, ink.rgb, step(0.84, hash(cell)) * smoothstep(0.13, 0.03, length(sp)) * 0.7 * arm * smoothstep(R * 0.45, R * 0.6, r) * smoothstep(R, R * 0.85, r));
    orbit(col, p, r, turn, R * 0.90, p1, 1.6, 5.0);
    orbit(col, p, r, turn, R * 0.73, p2, 1.3, 4.2);
    orbit(col, p, r, turn, R * 0.57, p3, 1.1, 3.6);
    fragColor = col * qt_Opacity;
}
