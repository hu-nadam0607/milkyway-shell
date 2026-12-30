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
    float rim;        // strength of the coloured edge
    float margin;     // room around the capsule, in pixels
    vec2 area;
    vec4 ground;      // colour of the bottom
    vec4 tint;
};

float pill(vec2 p, vec2 half_) { return length(vec2(max(abs(p.x) - half_.x + half_.y, 0.0), p.y)) - half_.y; }
void over(inout vec4 c, vec3 rgb, float a) { a = clamp(a, 0.0, 1.0); c = vec4(rgb * a, a) + c * (1.0 - a); }

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * area, h = area * 0.5 - margin;
    float d = pill(p, h), k = depth * power;
    // Which way the edge faces here: 1 at the top, -1 at the bottom
    vec2 n = vec2(sign(p.x) * max(abs(p.x) - h.x + h.y, 0.0), p.y);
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
    float low = smoothstep(-0.5, 1.0, p.y / h.y);
    over(c, mix(vec3(1.0), tint.rgb, 0.35), in_ * low * low * mix(0.032, 0.0, day) * min(1.6, k));
    float reach = 2.2 + 3.6 * k, blur = 1.5 + 4.0 * k;
    float shade = smoothstep(-blur, blur * 0.35, pill(p - vec2(0.9 * k, reach), h));
    over(c, mix(vec3(0.0), vec3(0.10, 0.16, 0.28), day), in_ * shade * mix(0.85, 0.30, day) * min(1.0, 0.45 + 0.4 * k));
    // The lower wall
    over(c, mix(tint.rgb, vec3(1.0), mix(0.15, 0.8, day)), in_ * exp(-e / (0.8 + 0.9 * k)) * pow(max(-up, 0.0), 1.4) * mix(0.10, 0.75, day) * k);
    // The coloured edge, stronger on the side in the light
    over(c, tint.rgb, (1.0 - smoothstep(0.25, 1.1, abs(d + 0.5))) * rim * (0.72 - 0.42 * up));
    fragColor = c * qt_Opacity;
}
