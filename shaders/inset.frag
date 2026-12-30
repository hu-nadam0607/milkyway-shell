#version 440
// A capsule sunk into the bar, lit from above: the upper lip throws a shadow inside, the lower wall and lip catch the light.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float depth;      // 1 at rest; more when the capsule draws together, less when it stretches
    float power;      // strength of the whole effect
    float day;        // 0 dark, 1 light theme
    float edge;       // strength of the coloured edge
    float radius;     // of its corners; half its height makes it a pill
    vec2 area;
    vec2 origin;      // where the picture starts, from the middle of the capsule
    vec2 cap;         // size of the capsule
    vec4 well;        // what hangs from it: left, right, bottom, curve towards the capsule; none if left = right
    vec4 ground;      // colour of the bottom
    vec4 tint;
};

float pill(vec2 p, vec2 h) {
    vec2 q = abs(p) - h + radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}
// The capsule and the well as one shape. The well starts at the middle of the capsule, so their right sides run on in one line.
float shape(vec2 p, vec2 h) {
    float a = pill(p, h);
    if (well.y <= well.x) return a;
    vec2 m = vec2(well.x + well.y, well.z) * 0.5, s = vec2(well.y - well.x, well.z) * 0.5;
    float c = p.y > m.y ? min(18.0, min(s.x, s.y)) : 0.0;
    vec2 q = abs(p - m) - s + c;
    float b = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - c;
    float r = well.w * (1.0 - smoothstep(well.x, m.x, p.x));      // only on the left; on the right they are flush
    return r < 0.01 ? min(a, b) : max(r, min(a, b)) - length(max(r - vec2(a, b), 0.0));
}
void over(inout vec4 c, vec3 rgb, float a) { a = clamp(a, 0.0, 1.0); c = vec4(rgb * a, a) + c * (1.0 - a); }

void main() {
    vec2 p = qt_TexCoord0 * area + origin, h = cap * 0.5;
    float d = shape(p, h), k = depth * power;
    // Which way the edge faces here: 1 at the top, -1 at the bottom
    vec2 n = well.y > well.x
        ? vec2(shape(p + vec2(0.5, 0.0), h) - shape(p - vec2(0.5, 0.0), h), shape(p + vec2(0.0, 0.5), h) - shape(p - vec2(0.0, 0.5), h))
        : sign(p) * max(abs(p) - h + radius, vec2(0.0));
    float up = dot(n / max(length(n), 0.001), vec2(-0.26, -0.966));
    float in_ = 1.0 - smoothstep(-0.5, 0.5, d), e = max(-d, 0.0);
    vec4 c = vec4(0.0);

    // The lip outside: a soft rounding, darker where it turns away from the light, bright below
    float o = max(d, 0.0), away = 1.0 - in_;
    over(c, vec3(0.0), away * exp(-o * o / 3.0) * max(up, 0.0) * mix(0.34, 0.10, day) * k);
    over(c, mix(mix(tint.rgb, vec3(1.0), 0.35), vec3(1.0), day), away * exp(-o * o / 1.6) * max(-up, 0.0) * mix(0.13, 0.95, day) * min(1.5, k));

    // The bottom, then the shadow of the upper lip falling on it; the deeper, the longer and softer
    over(c, ground.rgb, in_ * min(1.0, ground.a * (0.8 + 0.25 * k)));
    // Light reaches the bottom only further down, which makes it look hollow
    float bottom = well.y > well.x ? mix(h.y, well.z, smoothstep(-max(well.w, 1.0), 0.0, p.x - well.x)) : h.y;
    float low = smoothstep(-0.5, 1.0, 1.0 - (bottom - p.y) / h.y);
    over(c, mix(vec3(1.0), tint.rgb, 0.35), in_ * low * low * mix(0.032, 0.0, day) * min(1.6, k));
    float reach = 2.2 + 3.6 * k, blur = 1.5 + 4.0 * k;
    float shade = smoothstep(-blur, blur * 0.35, shape(p - vec2(0.9 * k, reach), h));
    over(c, mix(vec3(0.0), vec3(0.10, 0.16, 0.28), day), in_ * shade * mix(0.85, 0.30, day) * min(1.0, 0.45 + 0.4 * k));
    // The lower wall
    over(c, mix(tint.rgb, vec3(1.0), mix(0.15, 0.8, day)), in_ * exp(-e / (0.8 + 0.9 * k)) * pow(max(-up, 0.0), 1.4) * mix(0.10, 0.75, day) * k);
    // The coloured edge, stronger on the side in the light
    over(c, tint.rgb, (1.0 - smoothstep(0.25, 1.1, abs(d + 0.5))) * edge * (0.72 - 0.42 * up));
    fragColor = c * qt_Opacity;
}
