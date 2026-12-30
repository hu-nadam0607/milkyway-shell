#version 440
// Album cover in the music popup: melts into the glass evenly on all four sides.
// Without a cover it paints a small nebula in the accent colours.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float hasArt;
    float melt;
    vec2 area;
    vec4 c1;
    vec4 c2;
};
layout(binding = 1) uniform sampler2D art;
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * area;
    vec2 q = p / max(area.x, area.y);
    float r = length(q), swirl = 0.5 + 0.5 * sin(atan(q.y, q.x) * 2.0 + r * 14.0);
    vec3 col = mix(c1.rgb, c2.rgb, swirl) * (0.35 + 0.5 * exp(-r * r * 7.0));
    vec4 t = texture(art, q + 0.5);                            // empty while there is no picture
    col = mix(col, t.rgb, hasArt * t.a);
    // Distance from the edge of a rounded box, so the corners fade exactly like the sides
    float m = min(melt, 0.4 * min(area.x, area.y)), k = m * 1.25;
    vec2 d = abs(p) - area * 0.5 + k;
    float edge = min(max(d.x, d.y), 0.0) + length(max(d, 0.0)) - k;
    fragColor = vec4(col, 1.0) * (1.0 - smoothstep(-m, -1.0, edge)) * qt_Opacity;
}
