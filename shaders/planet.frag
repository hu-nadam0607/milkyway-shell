#version 440
// The weather tab in one draw: a planet with the current weather moving in its air, spiral arms with stardust behind it,
// and around it the day as an orbit: noon on top, midnight below, daylight lit, a sun or moon where the time is.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float px;       // size of the item in pixels
    float now;      // time of day 0..1, 0 = midnight, negative = unknown
    float rise;
    float down;
    float night;
    float spare;
    vec4 w1;        // clouds, rain, snow, fog
    vec4 w2;        // wind, thunder, clear sky, drizzle
    vec4 sky;       // colour of the air
    vec4 c1;
    vec4 c2;
    vec4 ink;
};
const float TAU = 6.2831853;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return 0.53 * noise(p) + 0.27 * noise(p * 2.1 + 17.1) + 0.14 * noise(p * 4.3 + 5.3) + 0.06 * noise(p * 8.7 + 31.0); }
void over(inout vec4 dst, vec3 c, float a) { a = clamp(a, 0.0, 1.0); dst = vec4(c * a, a) + dst * (1.0 - a); }
vec2 onOrbit(float day, float ro) { float a = (day - 0.5) * TAU; return ro * vec2(sin(a), -cos(a)); }

// Falling streaks or flakes in one layer; p in pixels
float streaks(vec2 p, float cellW, float cellH, float speed, float slant, float len, float w, float seed, float density) {
    p.x += p.y * slant;
    float col = floor(p.x / cellW), h = hash(vec2(col, seed));
    float y = p.y - t * speed * (0.8 + 0.4 * h) + h * 400.0;
    float row = floor(y / cellH), k = hash(vec2(col + seed, row));
    float fx = p.x - (col + 0.25 + 0.5 * k) * cellW, fy = y - row * cellH;
    return step(1.0 - density, k) * smoothstep(w, w * 0.3, abs(fx)) * smoothstep(0.0, len, fy) * smoothstep(len + 1.5, len, fy);
}
float flakes(vec2 p, float cell, float speed, float size, float seed) {
    p.x += sin(t * 0.7 + p.y * 0.05 + seed) * 5.0;
    p.y -= t * speed;
    vec2 i = floor(p / cell), f = p - (i + 0.5) * cell;
    f -= (vec2(hash(i + seed), hash(i + seed + 9.0)) - 0.5) * cell * 0.6;
    return step(0.35, hash(i + seed + 3.0)) * smoothstep(size + 0.6, size - 0.6, length(f));
}

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * px;
    float R = px * 0.5, r = length(p), rc = R * 0.64, ro = R * 0.90;
    float turn = fract(atan(p.x, -p.y) / TAU + 1.0);        // 0 = top, clockwise
    float day = fract(turn + 0.5);                          // the same as a time of day
    float spin = t * 0.10;
    vec4 col = vec4(0.0);

    // Spiral arms and stardust, as on the other tabs
    float arm = 0.5 + 0.5 * cos(2.0 * (atan(p.y, p.x) - spin) - 6.0 * log(max(r, 1.0) / R));
    over(col, mix(c1.rgb, c2.rgb, r / R), 0.42 * arm * arm * arm * smoothstep(R, R * 0.6, r));
    float cs = cos(-spin), sn = sin(-spin);
    vec2 g = vec2(cs * p.x - sn * p.y, sn * p.x + cs * p.y) / 9.0, cell = floor(g);
    vec2 sp = fract(g) - 0.3 - 0.4 * vec2(hash(cell + 7.0), hash(cell + 13.0));
    over(col, ink.rgb, step(0.80, hash(cell)) * smoothstep(0.13, 0.03, length(sp)) * (0.25 + 0.75 * arm) * smoothstep(R, R * 0.85, r));

    // The day: faint orbit, daylight brighter, what has passed of it lit
    bool known = now >= 0.0;
    float ring = abs(r - ro);
    over(col, ink.rgb, 0.16 * smoothstep(1.2, 0.4, ring));
    vec2 light = vec2(-0.5, -0.8);
    if (known) {
        float span = max(down - rise, 0.001), k = (day - rise) / span;
        float lit = step(0.0, k) * step(k, 1.0);
        over(col, c1.rgb, 0.38 * lit * smoothstep(1.9, 0.9, ring));
        float gone = lit * step(day, now) * smoothstep(0.0, 0.25, k);
        over(col, mix(c1.rgb, c2.rgb, k), gone * (0.95 * smoothstep(1.9, 0.9, ring) + 0.22 * exp(-ring * ring / 12.0)));
        for (int i = 0; i < 2; i++) over(col, c1.rgb, 0.9 * smoothstep(2.9, 2.0, length(p - onOrbit(i == 0 ? rise : down, ro))));
        vec2 s = onOrbit(now, ro);
        light = s / ro;
        float d = length(p - s);
        over(col, c2.rgb, 0.55 * exp(-d * d / 34.0));
        over(col, mix(vec3(1.0), c2.rgb, clamp(length(p - s - 1.2) / 9.0, 0.0, 1.0)), smoothstep(5.6, 4.6, d));
    }

    // Glow of the air just outside the planet, strongest towards the light
    vec2 q = p / rc;
    float rq = length(q), side = 0.5 + 0.5 * dot(q / max(rq, 0.001), light);
    vec3 air = mix(c1.rgb, vec3(1.0), 0.25);
    over(col, air, step(1.0, rq) * (0.12 + 0.45 * side) * exp(-(r - rc) / 5.0));

    if (rq < 1.02) {
        float calm = 1.0 - 0.65 * exp(-dot(q * vec2(1.0, 1.9), q * vec2(1.0, 1.9)) * 3.5);     // less falls in front of the figure
        float z = sqrt(max(0.0, 1.0 - rq * rq));
        vec2 uv = vec2(atan(q.x, z + 0.05), asin(clamp(q.y, -1.0, 1.0)));       // bends the weather around the globe
        float lamp = clamp(0.55 * dot(q, light) + 0.75 * z, 0.0, 1.0);          // lit side
        float shade = mix(0.42 + 0.58 * lamp, 0.34 + 0.34 * lamp, night);
        vec3 c = sky.rgb * (0.62 + 0.38 * fbm(uv * 1.7 + 3.0));
        c = mix(c, c2.rgb, 0.10 + 0.12 * (1.0 - z));

        float starlight = 0.0;

        // Clear sky: sunshine from the lit side, stars at night
        vec3 warm = vec3(1.0, 0.76, 0.36);
        float beam = 0.75 + 0.25 * sin(atan(q.y - light.y, q.x - light.x) * 14.0 + t * 0.35);
        c += warm * w2.z * (1.0 - night) * beam * 0.85 * exp(-dot(q - light * 0.95, q - light * 0.95) * 1.5);
        vec2 sg = p / 11.0, sc = floor(sg);
        float star = step(0.50, hash(sc + 2.0)) * smoothstep(0.15, 0.04, length(fract(sg) - 0.5 - 0.6 * (vec2(hash(sc), hash(sc + 5.0)) - 0.5)));
        starlight = star * w2.z * night * (0.65 + 0.35 * sin(t * 1.8 + hash(sc) * 40.0));

        // Clouds drift around the globe, stretched out by wind
        float haste = 0.07 + 0.38 * w2.x;
        float n = fbm(vec2(uv.x * mix(1.9, 1.1, w2.x) - t * haste, uv.y * mix(3.0, 5.5, w2.x) + 0.35 * sin(uv.x * 1.5 + t * 0.12)));
        float cl = smoothstep(0.78 - 0.50 * w1.x, 1.02 - 0.42 * w1.x, n + 0.05) * step(0.01, w1.x);
        vec3 cloud = mix(mix(vec3(0.90, 0.93, 0.98), sky.rgb, 0.30), vec3(0.30, 0.31, 0.44), max(0.65 * w2.y, 0.40 * w1.y));
        c = mix(c, cloud * (0.80 + 0.35 * n), cl * 0.80);
        c = c * shade + starlight * (1.0 - cl);
        c += vec3(0.80, 0.87, 1.0) * w2.z * night * 0.55 * smoothstep(0.80, 1.05, length(q + light * 0.22));     // moonlit edge

        // Fog in slow bands
        float band = fbm(vec2(uv.x * 0.9 + t * 0.06, uv.y * 4.5 - t * 0.03));
        c = mix(c, vec3(0.80, 0.84, 0.90) * mix(1.0, 0.55, night), w1.w * smoothstep(0.25, 0.75, band) * 0.62);

        // Thunder: a flash now and then, its bolt a new shape each time
        if (w2.y > 0.0) {
            float beat = t / 3.3, id = floor(beat), f = fract(beat) * 3.3 - 1.4 * hash(vec2(id, 4.0));
            float flash = f > 0.0 ? exp(-f * 2.6) * (0.7 + 0.3 * sin(f * 60.0)) : 0.0;
            float bx = (hash(vec2(id, 1.0)) - 0.5) * 0.9 + (noise(vec2(q.y * 3.1, id * 3.7)) - 0.5) * 0.55 + (noise(vec2(q.y * 11.0, id)) - 0.5) * 0.12;
            float bd = abs(q.x - bx) * rc, on = smoothstep(-0.75, -0.6, q.y);
            c += vec3(0.72, 0.68, 1.0) * flash * (0.26 + on * 0.6 * exp(-bd * bd / 60.0));
            c = mix(c, vec3(1.0, 0.98, 0.9), clamp(flash * 2.6, 0.0, 1.0) * on * smoothstep(2.3, 0.8, bd));
        }

        // Rain, drizzle, snow
        vec3 drop = vec3(0.78, 0.88, 1.0);
        if (w1.y > 0.0) c = mix(c, drop, calm * w1.y * (0.75 * streaks(p, 7.0, 46.0, 210.0, 0.16, 15.0, 1.1, 1.0, 0.75) + 0.45 * streaks(p + 3.0, 5.0, 34.0, 150.0, 0.16, 9.0, 0.8, 5.0, 0.75)));
        if (w2.w > 0.0) c = mix(c, drop, calm * w2.w * 0.55 * (streaks(p, 6.0, 22.0, 52.0, 0.05, 5.0, 0.9, 2.0, 0.7) + streaks(p + 2.0, 5.0, 17.0, 38.0, 0.05, 3.5, 0.7, 8.0, 0.7)));
        if (w1.z > 0.0) c = mix(c, vec3(0.97, 0.98, 1.0), calm * w1.z * clamp(0.95 * flakes(p, 17.0, 22.0, 1.6, 1.0) + 0.75 * flakes(p, 12.0, 14.0, 1.2, 4.0) + 0.5 * flakes(p, 9.0, 9.0, 0.8, 7.0), 0.0, 1.0));

        // Gusts: bright threads running ahead
        if (w2.x > 0.0) {
            float lane = floor(p.y / 11.0 + 0.8 * sin(p.x * 0.03 + t)), lh = hash(vec2(lane, 3.0));
            float ly = fract(p.y / 11.0 + 0.8 * sin(p.x * 0.03 + t)) - 0.5;
            float run = fract(p.x / 190.0 - t * (0.7 + 0.8 * lh) + lh * 7.0);
            c = mix(c, vec3(0.90, 0.96, 1.0), w2.x * 0.65 * smoothstep(0.55, 1.0, run) * smoothstep(0.13, 0.03, abs(ly)) * step(0.35, lh));
        }

        // The edge catches the light; the middle is calmed a little so that the temperature stays readable
        float rim = pow(1.0 - z, 3.0);
        c += air * rim * (0.10 + 0.55 * side);
        c *= 1.0 - 0.24 * exp(-dot(q * vec2(1.0, 1.7), q * vec2(1.0, 1.7)) * 3.0);
        over(col, clamp(c, 0.0, 1.0), smoothstep(0.6, -0.6, r - rc));
    }
    over(col, mix(c1.rgb, vec3(1.0), 0.25), 0.60 * smoothstep(1.3, 0.4, abs(r - rc)));
    fragColor = col * qt_Opacity;
}
