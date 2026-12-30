.pragma library
// Colour arithmetic for the light theme. The code names every colour as it looks in the dark theme;
// light() finds its daytime counterpart. Results are kept, so each colour is worked out once.

const GLASS = 0.925;          // luminance of the light glass, the background everything has to be readable on
const known = {};

function channels(hex) {
    const h = hex.slice(1), o = h.length === 8 ? 2 : 0, n = i => parseInt(h.substr(i, 2), 16) / 255;
    return { a: o ? n(0) : 1, r: n(o), g: n(o + 2), b: n(o + 4) };
}
function luminance(r, g, b) {
    const f = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b);
}
function contrast(l1, l2) { return (Math.max(l1, l2) + 0.05) / (Math.min(l1, l2) + 0.05); }

function light(hex) {
    if (known[hex] !== undefined) return known[hex];
    const c = channels(hex), hi = Math.max(c.r, c.g, c.b), lo = Math.min(c.r, c.g, c.b), l = (hi + lo) / 2;
    let out;
    if (hi - lo > 0.28) out = readable(Qt.rgba(c.r, c.g, c.b, c.a), true);     // a real colour: same hue, deep enough to read
    else if (c.a < 1) out = l > 0.5 ? Qt.rgba(0.07, 0.14, 0.27, c.a * 0.8)      // white veil -> navy ink
        : Qt.rgba(0.07, 0.14, 0.27, 0.025 + c.a * 0.09);                        // dark well -> slightly recessed
    else out = l < 0.35 ? Qt.hsla(0.6, 0.35, 1.02 - 0.72 * l, 1)                // dark plate -> pale one
        : Qt.hsla(0.6, 0.38 - 0.18 * (1 - l), 0.11 + 0.6 * (1 - l), 1);         // text: brightest becomes darkest
    known[hex] = out;
    return out;
}

// Shifts a colour's lightness just until it stands out from the glass; the hue stays
function readable(c, isLight) {
    const bg = isLight ? GLASS : 0.004, want = isLight ? 4.5 : 3.0, s = c.hslSaturation, h = Math.max(0, c.hslHue);
    let l = c.hslLightness;
    if (contrast(luminance(c.r, c.g, c.b), bg) >= want) return c;
    let q = c;
    for (let i = 0; i < 40 && contrast(luminance(q.r, q.g, q.b), bg) < want; i++) {
        l += isLight ? -0.02 : 0.02;
        q = Qt.hsla(h, s, l, c.a);
    }
    return q;
}
function mix(a, b, k) { return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, a.a); }
