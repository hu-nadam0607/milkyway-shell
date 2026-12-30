#version 440
// The media tab's "planetary system" in one draw: cover in the centre, a corona of sound around it,
// spiral arms with stardust, and on the outside the playback orbit with a planet showing the position.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float spin;
    float hasArt;
    vec4 lo;      // sound levels 1-4
    vec4 hi;      // sound levels 5-8
    vec4 c1;
    vec4 c2;
    vec2 area;
    vec4 ink;     // rings and stardust
    vec4 core;    // centre without a cover
};
layout(binding = 1) uniform sampler2D art;
const float TAU = 6.2831853;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float level(float x) {
    return dot(lo, max(vec4(0.0), 1.0 - abs(vec4(0.0, 1.0, 2.0, 3.0) - x)))
         + dot(hi, max(vec4(0.0), 1.0 - abs(vec4(4.0, 5.0, 6.0, 7.0) - x)));
}
void over(inout vec4 dst, vec3 c, float a) { a = clamp(a, 0.0, 1.0); dst = vec4(c * a, a) + dst * (1.0 - a); }

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * area;
    float R = min(area.x, area.y) * 0.5, r = length(p);
    float rc = R * 0.55, ro = R * 0.90;
    float turn = fract(atan(p.x, -p.y) / TAU + 1.0);        // 0 = top, clockwise
    vec4 col = vec4(0.0);

    // Spiral arms and stardust
    float arm = 0.5 + 0.5 * cos(2.0 * (atan(p.y, p.x) - spin) - 6.0 * log(max(r, 1.0) / R));
    float disk = smoothstep(R, R * 0.6, r);
    over(col, mix(c1.rgb, c2.rgb, r / R), 0.42 * arm * arm * arm * disk);
    float cs = cos(-spin), sn = sin(-spin);
    vec2 g = vec2(cs * p.x - sn * p.y, sn * p.x + cs * p.y) / 9.0, cell = floor(g);
    float h = hash(cell);
    vec2 sp = fract(g) - 0.3 - 0.4 * vec2(hash(cell + 7.0), hash(cell + 13.0));
    over(col, ink.rgb, step(0.80, h) * smoothstep(0.13, 0.03, length(sp)) * (0.25 + 0.75 * arm) * smoothstep(R, R * 0.85, r));

    // Corona: 56 rays, mirrored left and right
    float n = turn * 56.0, mid = (floor(n) + 0.5) / 56.0;
    float len = R * (0.018 + 0.23 * level(abs(mid * 2.0 - 1.0) * 7.0));
    float r0 = rc + 5.0, w = abs(fract(n) - 0.5) * TAU * r / 56.0;
    over(col, mix(c1.rgb, c2.rgb, clamp((r - r0) / (R * 0.22), 0.0, 1.0)), smoothstep(1.9, 0.9, w) * smoothstep(-0.6, 0.6, r - r0) * smoothstep(0.6, -0.6, r - r0 - len));

    // Orbit and planet
    float ring = abs(r - ro);
    over(col, ink.rgb, 0.16 * smoothstep(1.2, 0.4, ring));
    if (progress > 0.0) {
        float done = step(turn, progress) * smoothstep(0.0, max(0.001, min(0.3, progress * 0.7)), turn);
        over(col, mix(c1.rgb, c2.rgb, turn / max(progress, 0.001)), done * (0.95 * smoothstep(1.9, 0.9, ring) + 0.22 * exp(-ring * ring / 12.0)));
        vec2 pl = ro * vec2(sin(progress * TAU), -cos(progress * TAU));
        float dp = length(p - pl);
        over(col, c2.rgb, 0.55 * exp(-dp * dp / 34.0));
        over(col, mix(vec3(1.0), c2.rgb, clamp(length(p - pl - vec2(1.2, 1.2)) / 9.0, 0.0, 1.0)), smoothstep(5.6, 4.6, dp));
    }

    // Cover, or a glowing core if there is none
    float inside = smoothstep(0.6, -0.6, r - rc);
    vec3 heart = mix(core.rgb, mix(c1.rgb, vec3(1.0), exp(-r * r / (rc * rc * 0.035))), exp(-r * r / (rc * rc * 0.22)) * 0.9 + 0.25 * arm * (1.0 - r / rc));
    over(col, hasArt > 0.5 ? texture(art, p / rc * 0.5 + 0.5).rgb : heart, inside);
    over(col, mix(c1.rgb, vec3(1.0), 0.25), 0.75 * smoothstep(1.3, 0.4, abs(r - rc)));
    fragColor = col * qt_Opacity;
}
