import QtQuick
import qs.core

// Animated weather.
// fx: sun | partly | cloudy | fog | drizzle | rain | thunder | wind | snow
Item {
    id: scene

    property string fx: "cloudy"
    property bool night: false
    property bool running: true

    property real t: 0
    property var parts: []
    property var stars: []
    property real flash: 0
    property real nextFlash: 1.5
    property var bolt: []

    function rnd(a, b) { return a + Math.random() * (b - a); }

    function rebuild() {
        var w = Math.max(1, width), h = Math.max(1, height), p = [], i;
        function add(kind, n, make) {
            for (var k = 0; k < n; k++) {
                var o = make(k); o.kind = kind;
                if (kind === "rain") o.c = Qt.rgba(170 / 255, 206 / 255, 1, o.a);
                else if (kind === "mist") o.c = Qt.rgba(205 / 255, 222 / 255, 242 / 255, o.a);
                else if (kind === "snow") o.c = Qt.rgba(248 / 255, 251 / 255, 1, o.a);
                p.push(o);
            }
        }
        var rainy = fx === "rain" || fx === "thunder";
        if (rainy) add("rain", fx === "thunder" ? 130 : 100, function() {
            var z = Math.random();
            return { x: rnd(0, w + 60), y: rnd(-h, h), v: 260 + z * 240, len: 8 + z * 10, a: 0.22 + z * 0.4, splash: -1, sx: 0 };
        });
        if (fx === "drizzle" || fx === "snow") add("mist", fx === "snow" ? 55 : 150, function() {
            return { x: rnd(0, w), y: rnd(0, h), v: rnd(28, 62), ph: rnd(0, 6.28), a: rnd(0.18, 0.5), len: rnd(2, 4.5) };
        });
        if (fx === "snow") add("snow", 85, function() {
            var z = Math.random();
            return { x: rnd(0, w), y: rnd(0, h), v: 16 + z * 34, r: 0.9 + z * 2.3, ph: rnd(0, 6.28), sw: rnd(6, 18), a: 0.45 + z * 0.5 };
        });
        if (fx === "wind") {
            add("gust", 15, function() {
                return { x: rnd(-w * 0.4, w), y: rnd(10, h - 14), v: rnd(170, 360), len: rnd(90, 210), amp: rnd(2, 8), ph: rnd(0, 6.28), a: rnd(0.2, 0.55), curl: Math.random() < 0.4 };
            });
            add("leaf", 9, function() {
                return { x: rnd(0, w), y: rnd(10, h - 10), v: rnd(120, 230), ph: rnd(0, 6.28), s: rnd(3, 5.5), spin: rnd(3, 7) };
            });
        }
        parts = p;

        var st = [];
        for (i = 0; i < 45; i++) st.push({ x: rnd(0, w), y: rnd(0, h * 0.85), r: rnd(0.5, 1.4), ph: rnd(0, 6.28) });
        stars = st;
        flash = 0;
        nextFlash = t + 1.2;
        canvas.requestPaint();
    }

    onFxChanged: rebuild()
    onNightChanged: canvas.requestPaint()
    onWidthChanged: rebuild()
    onHeightChanged: rebuild()

    Timer {
        interval: 33
        repeat: true
        running: scene.running && scene.visible && !Theme.lean
        onTriggered: { scene.step(0.033); if (scene.canvasLive) canvas.requestPaint(); }
    }

    function step(dt) {
        var w = width, h = height;
        t += dt;
        for (var i = 0; i < parts.length; i++) {
            var p = parts[i];
            if (p.kind === "rain") {
                if (p.splash >= 0) {
                    p.splash += dt * 4;
                    if (p.splash > 1) { p.splash = -1; p.y = rnd(-60, -5); p.x = rnd(0, w + 60); }
                } else {
                    p.y += p.v * dt; p.x -= p.v * 0.16 * dt;
                    if (p.y > h - 4) { p.splash = 0; p.sx = p.x; }
                }
            } else if (p.kind === "mist") {
                p.y += p.v * dt; p.x += Math.sin(t * 0.8 + p.ph) * 9 * dt;
                if (p.y > h) { p.y = -4; p.x = rnd(0, w); }
            } else if (p.kind === "snow") {
                p.y += p.v * dt;
                if (p.y > h + 4) { p.y = -5; p.x = rnd(0, w); }
            } else if (p.kind === "gust") {
                p.x += p.v * dt;
                if (p.x - p.len > w) { p.x = rnd(-120, 0); p.y = rnd(10, h - 14); }
            } else if (p.kind === "leaf") {
                p.x += p.v * (0.75 + 0.35 * Math.sin(t * 1.7 + p.ph)) * dt;
                p.y += Math.sin(t * 2.4 + p.ph) * 26 * dt;
                if (p.x > w + 10) { p.x = -10; p.y = rnd(12, h - 12); }
            }
        }
        if (fx === "thunder") {
            flash = Math.max(0, flash - dt * 2.6);
            if (t > nextFlash) {
                flash = 1;
                nextFlash = t + rnd(2.2, 5.0);
                var bx = rnd(w * 0.36, w * 0.62), by = 22, b = [{ x: bx, y: by }];
                while (by < h - 12) { by += rnd(10, 20); bx += rnd(-13, 13); b.push({ x: bx, y: by }); }
                bolt = b;
            }
        }
    }

    // --- Sky, clouds and fog are drawn by the GPU. "partly" stays on the Canvas, because its sun sits behind the clouds. ---
    readonly property bool gpu: fx !== "partly"
    readonly property bool canvasLive: !gpu || (fx !== "cloudy" && fx !== "fog")
    readonly property var sky: {
        if (night && (fx === "sun" || fx === "partly")) return ["26,34,84", "58,48,110"];
        return {
            sun: ["70,130,205", "255,170,80"], partly: ["70,115,180", "150,170,200"],
            cloudy: ["80,95,120", "110,122,145"], fog: ["120,132,148", "150,160,175"],
            drizzle: ["70,88,112", "105,122,145"], rain: ["42,62,98", "60,84,122"],
            thunder: ["38,34,74", "70,58,116"], wind: ["64,112,130", "100,140,150"],
            snow: ["92,116,156", "160,180,210"]
        }[fx] || ["80,95,120", "110,122,145"];
    }
    // [clouds, colour, alpha, speed, yMax, fog bands, fog alpha]
    readonly property var layers: ({
        cloudy: [9, night ? "110,122,150" : "196,208,224", 0.36, 11, height * 0.7, 0, 0],
        fog: [0, "0,0,0", 0, 0, 0, 13, 0.30],
        drizzle: [6, "150,164,184", 0.30, 6, 22, 5, 0.13],
        rain: [7, "112,128,156", 0.42, 9, 20, 0, 0],
        thunder: [8, "86,82,124", 0.55, 13, 22, 0, 0],
        wind: [5, "190,212,220", 0.24, 62, height * 0.4, 0, 0],
        snow: [6, "190,204,226", 0.28, 6, 18, 5, 0.14]
    }[fx] || [0, "0,0,0", 0, 0, 0, 0, 0])
    function premul(c, a) { const v = c.split(",").map(x => Number(x) / 255); return Qt.vector4d(v[0] * a, v[1] * a, v[2] * a, a); }
    ShaderEffect {
        anchors.fill: parent
        visible: scene.gpu
        property real t: scene.t
        property size area: Qt.size(width, height)
        property vector4d sky0: scene.premul(scene.sky[0], 0.42)
        property vector4d sky1: scene.premul(scene.sky[1], 0.18)
        property vector4d cloudColor: { const v = scene.layers[1].split(",").map(x => Number(x) / 255); return Qt.vector4d(v[0], v[1], v[2], scene.layers[2]); }
        property vector4d cloud: Qt.vector4d(scene.layers[0], scene.layers[3], scene.layers[4], scene.layers[5])
        property real fogA: scene.layers[6]
        fragmentShader: Qt.resolvedUrl("../shaders/weather.frag.qsb")
    }

    Canvas {
        id: canvas
        anchors.fill: parent

        function cloud(ctx, x, y, s, rgb, a) {
            var blobs = [[-34, 6, 20], [-14, -6, 25], [12, -10, 29], [36, 4, 21], [2, 9, 25]];
            for (var i = 0; i < blobs.length; i++) {
                var bx = x + blobs[i][0] * s, by = y + blobs[i][1] * s, r = blobs[i][2] * s;
                var g = ctx.createRadialGradient(bx, by, 0, bx, by, r);
                g.addColorStop(0, "rgba(" + rgb + "," + a + ")");
                g.addColorStop(0.55, "rgba(" + rgb + "," + (a * 0.75) + ")");
                g.addColorStop(1, "rgba(" + rgb + ",0)");
                ctx.fillStyle = g;
                ctx.beginPath(); ctx.arc(bx, by, r, 0, 6.2832, false); ctx.fill();
            }
        }

        function clouds(ctx, n, rgb, a, speed, yMax) {
            var span = width + 260;
            for (var i = 0; i < n; i++) {
                var x = ((i * span / n + scene.t * speed * (1 + (i % 3) * 0.35)) % span) - 130;
                var y = 14 + ((i * 37) % 100) / 100 * yMax;
                cloud(ctx, x, y, 1.0 + (i % 3) * 0.32, rgb, a);
            }
        }

        function sun(ctx, x, y, r) {
            var pulse = 1 + 0.05 * Math.sin(scene.t * 1.6);
            var g = ctx.createRadialGradient(x, y, 0, x, y, r * 4.4 * pulse);
            g.addColorStop(0, "rgba(255,205,96,0.55)");
            g.addColorStop(0.35, "rgba(255,176,64,0.20)");
            g.addColorStop(1, "rgba(255,160,50,0)");
            ctx.fillStyle = g;
            ctx.beginPath(); ctx.arc(x, y, r * 4.4 * pulse, 0, 6.2832, false); ctx.fill();
            ctx.save();
            ctx.translate(x, y);
            ctx.rotate(scene.t * 0.22);
            ctx.lineCap = "round";
            for (var i = 0; i < 12; i++) {
                ctx.rotate(6.2832 / 12);
                var l = r * (i % 2 === 0 ? 0.75 : 0.45) * (1 + 0.22 * Math.sin(scene.t * 2.2 + i));
                ctx.strokeStyle = "rgba(255,214,120,0.8)";
                ctx.lineWidth = 2.4;
                ctx.beginPath(); ctx.moveTo(r * 1.32, 0); ctx.lineTo(r * 1.32 + l, 0); ctx.stroke();
            }
            ctx.restore();
            var c = ctx.createRadialGradient(x - r * 0.3, y - r * 0.3, 0, x, y, r);
            c.addColorStop(0, "#FFF3C4");
            c.addColorStop(1, "#FFC04A");
            ctx.fillStyle = c;
            ctx.beginPath(); ctx.arc(x, y, r, 0, 6.2832, false); ctx.fill();
        }

        function moon(ctx, x, y, r) {
            for (var i = 0; i < scene.stars.length; i++) {
                var s = scene.stars[i];
                ctx.fillStyle = "rgba(230,238,255," + (0.35 + 0.35 * Math.sin(scene.t * 1.8 + s.ph)) + ")";
                ctx.beginPath(); ctx.arc(s.x, s.y, s.r, 0, 6.2832, false); ctx.fill();
            }
            var g = ctx.createRadialGradient(x, y, r * 0.6, x, y, r * (3.0 + 0.2 * Math.sin(scene.t)));
            g.addColorStop(0, "rgba(190,208,255,0.32)");
            g.addColorStop(1, "rgba(190,208,255,0)");
            ctx.fillStyle = g;
            ctx.beginPath(); ctx.arc(x, y, r * 3.3, 0, 6.2832, false); ctx.fill();
            // Crescent: outer arc, then the inner one back
            ctx.fillStyle = "#E9EFFF";
            ctx.beginPath();
            ctx.arc(x, y, r, -Math.PI / 2, Math.PI / 2, false);
            ctx.quadraticCurveTo(x + r * 0.75, y, x, y - r);
            ctx.closePath(); ctx.fill();
        }

        onPaint: {
            var ctx = getContext("2d");
            var w = width, h = height, fx = scene.fx, n = scene.night, i, p;
            ctx.clearRect(0, 0, w, h);

            if (!scene.gpu) {
                var bg = ctx.createLinearGradient(0, 0, 0, h);
                bg.addColorStop(0, "rgba(" + scene.sky[0] + ",0.42)");
                bg.addColorStop(1, "rgba(" + scene.sky[1] + ",0.18)");
                ctx.fillStyle = bg;
                ctx.fillRect(0, 0, w, h);
            }

            var cx = w * 0.5, cy = h * 0.47;
            if (fx === "sun") { if (n) moon(ctx, cx, cy, 26); else sun(ctx, cx, cy, 24); }
            else if (fx === "partly") {
                if (n) moon(ctx, cx, cy - 12, 22); else sun(ctx, cx, cy - 12, 20);
                clouds(ctx, 4, n ? "120,132,168" : "225,234,246", 0.42, 9, h * 0.6);
            }

            if (fx === "thunder" && scene.flash > 0) {
                ctx.fillStyle = "rgba(205,200,255," + (scene.flash * 0.28) + ")";
                ctx.fillRect(0, 0, w, h);
                if (scene.flash > 0.25 && scene.bolt.length > 1) {
                    for (var pass = 0; pass < 2; pass++) {
                        ctx.beginPath();
                        ctx.moveTo(scene.bolt[0].x, scene.bolt[0].y);
                        for (i = 1; i < scene.bolt.length; i++) ctx.lineTo(scene.bolt[i].x, scene.bolt[i].y);
                        ctx.lineWidth = pass === 0 ? 7 : 2.2;
                        ctx.strokeStyle = pass === 0 ? "rgba(170,150,255," + (0.35 * scene.flash) + ")" : "rgba(255,250,225," + scene.flash + ")";
                        ctx.stroke();
                    }
                }
            }

            ctx.lineCap = "round";
            for (i = 0; i < scene.parts.length; i++) {
                p = scene.parts[i];
                if (p.kind === "rain") {
                    if (p.splash >= 0) {
                        ctx.strokeStyle = "rgba(180,212,255," + (0.5 * (1 - p.splash)) + ")";
                        ctx.lineWidth = 1;
                        ctx.beginPath(); ctx.arc(p.sx, h - 2, 1 + p.splash * 5, Math.PI, 2 * Math.PI, false); ctx.stroke();
                    } else {
                        ctx.strokeStyle = p.c;
                        ctx.lineWidth = 1.3;
                        ctx.beginPath(); ctx.moveTo(p.x, p.y); ctx.lineTo(p.x + p.len * 0.16, p.y - p.len); ctx.stroke();
                    }
                } else if (p.kind === "mist") {
                    ctx.strokeStyle = p.c;
                    ctx.lineWidth = 0.9;
                    ctx.beginPath(); ctx.moveTo(p.x, p.y); ctx.lineTo(p.x, p.y - p.len); ctx.stroke();
                } else if (p.kind === "snow") {
                    ctx.fillStyle = p.c;
                    ctx.beginPath(); ctx.arc(p.x + Math.sin(scene.t * 0.9 + p.ph) * p.sw, p.y, p.r, 0, 6.2832, false); ctx.fill();
                } else if (p.kind === "gust") {
                    var g = ctx.createLinearGradient(p.x - p.len, 0, p.x, 0);
                    g.addColorStop(0, "rgba(220,240,246,0)");
                    g.addColorStop(1, "rgba(220,240,246," + p.a + ")");
                    ctx.strokeStyle = g;
                    ctx.lineWidth = 1.6;
                    ctx.beginPath();
                    for (var k = 0; k <= 12; k++) {
                        var gx = p.x - p.len + p.len * k / 12;
                        var gy = p.y + Math.sin(k * 0.45 + p.ph + scene.t * 1.5) * p.amp;
                        if (k === 0) ctx.moveTo(gx, gy); else ctx.lineTo(gx, gy);
                    }
                    if (p.curl) ctx.arc(gx, gy - 6, 6, Math.PI / 2, -Math.PI * 0.75, true);
                    ctx.stroke();
                } else if (p.kind === "leaf") {
                    ctx.save();
                    ctx.translate(p.x, p.y);
                    ctx.rotate(scene.t * p.spin + p.ph);
                    ctx.fillStyle = i % 2 === 0 ? "rgba(226,160,82,0.85)" : "rgba(160,190,104,0.8)";
                    ctx.beginPath();
                    ctx.moveTo(-p.s, 0);
                    ctx.quadraticCurveTo(0, -p.s, p.s, 0);
                    ctx.quadraticCurveTo(0, p.s, -p.s, 0);
                    ctx.fill();
                    ctx.restore();
                }
            }
        }
    }
}
