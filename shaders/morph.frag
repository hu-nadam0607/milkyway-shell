#version 440
// The shape of everything that grows out of the frame: a rounded box melting into it,
// filled with glass and given a coloured rim. Antialiased, worked out per frame on the GPU.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float fillet;
    float corner;
    float amount;
    float pulse;
    float reach;      // how far the shadow goes, in pixels
    float strength;   // and how dark it is at the edge
    vec2 area;
    vec4 box;     // x1, y1, x2, y2
    vec4 edges;   // inner edges of the frame: left, top, right, bottom
    vec4 c1;
    vec4 c2;
};
layout(binding = 1) uniform sampler2D glassTex;

// Same falloff as the frame's shadow (assets/frameshadow.png)
float shade(float dist) {
    float k = clamp(1.0 - dist / max(reach, 1.0), 0.0, 1.0);
    return strength * k * k;
}

void main() {
    if (amount <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 p = qt_TexCoord0 * area;
    vec2 q = abs(p - (box.xy + box.zw) * 0.5) - (box.zw - box.xy) * 0.5 + corner;
    float db = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
    float f = min(min(p.x - edges.x, edges.z - p.x), min(p.y - edges.y, edges.w - p.y));
    float r = max(fillet, 0.001);
    vec2 u = max(vec2(r - db, r - f), 0.0);
    float d = max(r, min(db, f)) - length(u);

    // Also covers the frame's own 1 px hairline, so no seam is left
    float cover = f > 0.0 ? 1.0 - smoothstep(-0.5, 0.5, d) : step(-1.01, f) * step(db, r);
    vec4 col = texture(glassTex, qt_TexCoord0) * cover;

    // Shadow along the moving edge. It lies on top of the frame's own, so the two deepen where they meet,
    // just like in the frame's corners. Runs out before the window ends, so it is never cut off.
    vec2 room = smoothstep(vec2(0.0), vec2(6.0), min(p, area - p));
    float sh = f > 0.0 ? shade(max(db, 0.0)) * amount * room.x * smoothstep(0.0, 6.0, area.y - p.y) : 0.0;
    col.a += sh * (1.0 - cover);

    float x1 = max(box.x, edges.x), x2 = min(box.z, edges.z);
    float t = clamp((p.x - x1) / max(1.0, x2 - x1), 0.0, 1.0);
    vec3 rc = mix(c1.rgb, c2.rgb, smoothstep(0.0, 1.0, 1.0 - abs(2.0 * t - 1.0)));
    float fade = step(0.0, f) * smoothstep(0.0, max(r, 2.0), f);
    float line = 1.0 - smoothstep(0.35, 1.35, abs(d));
    float glow = exp(-d * d / 7.0);
    float ra = clamp(fade * amount * (0.92 * line + (0.26 + 0.5 * pulse) * glow), 0.0, 1.0);
    fragColor = vec4(mix(col.rgb, rc, ra), col.a * (1.0 - ra) + ra) * qt_Opacity;
}
