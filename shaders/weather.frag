#version 440
// The slow layers of the weather: sky, clouds, fog (drops and flakes stay on the Canvas)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    vec2 area;
    vec4 sky0;       // premultiplied colours
    vec4 sky1;
    vec4 cloudColor; // rgb + alpha (not premultiplied)
    vec4 cloud;      // count, speed, yMax, fog bands
    float fogA;
};
const vec3 blobs[5] = vec3[5](vec3(-34.0, 6.0, 20.0), vec3(-14.0, -6.0, 25.0), vec3(12.0, -10.0, 29.0), vec3(36.0, 4.0, 21.0), vec3(2.0, 9.0, 25.0));

vec4 over(vec4 dst, vec3 rgb, float a) { return vec4(rgb * a, a) + dst * (1.0 - a); }

void main() {
    vec2 p = qt_TexCoord0 * area;
    vec4 c = mix(sky0, sky1, qt_TexCoord0.y);
    float span = area.x + 260.0;
    int n = int(cloud.x);
    for (int i = 0; i < n; i++) {
        float fi = float(i), m3 = mod(fi, 3.0);
        float x = mod(fi * span / cloud.x + t * cloud.y * (1.0 + m3 * 0.35), span) - 130.0;
        float y = 14.0 + mod(fi * 37.0, 100.0) / 100.0 * cloud.z;
        float s = 1.0 + m3 * 0.32;
        if (abs(p.x - x) > 60.0 * s || abs(p.y - y) > 42.0 * s) continue;
        for (int k = 0; k < 5; k++) {
            float d = distance(p, vec2(x, y) + blobs[k].xy * s) / (blobs[k].z * s);
            if (d < 1.0) c = over(c, cloudColor.rgb, cloudColor.a * (d < 0.55 ? mix(1.0, 0.75, d / 0.55) : 0.75 * (1.0 - (d - 0.55) / 0.45)));
        }
    }
    int fogs = int(cloud.w);
    float fspan = area.x + 520.0;
    for (int i = 0; i < fogs; i++) {
        float fi = float(i);
        float raw = mod(fi * 211.0 + t * (13.0 + mod(fi, 4.0) * 7.0), fspan);
        float x = (mod(fi, 2.0) < 0.5 ? raw : fspan - raw) - 260.0;
        float y = area.y * (0.15 + 0.85 * fract(fi * 0.37)) + sin(t * 0.5 + fi) * 6.0;
        float d = length((p - vec2(x, y)) / vec2(1.0, 0.17)) / 210.0;
        if (d < 1.0) c = over(c, vec3(214.0, 224.0, 236.0) / 255.0, fogA * (d < 0.5 ? mix(1.0, 0.5, d / 0.5) : 1.0 - d));
    }
    fragColor = c * qt_Opacity;
}
