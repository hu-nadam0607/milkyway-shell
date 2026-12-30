.pragma library
// Arithmetic of the Monitor page: sizes, labels, and where screens may go. A screen is what scripts/screens.py prints.

function hz(r) {
    const v = r / 1000, n = Math.round(v);
    return Math.abs(v - n) < 0.03 ? String(n) : v.toFixed(2);
}
function modeText(m) { return m.w + "x" + m.h + "@" + (m.r / 1000).toFixed(3); }

// Every size once, largest first; the very small ones only if in use
function sizes(o) {
    const out = [];
    o.modes.forEach((m, i) => {
        const cur = m.w === o.modes[o.mode].w && m.h === o.modes[o.mode].h;
        const old = out.find(s => s.w === m.w && s.h === m.h);
        if (old) { old.best = old.best || m.best; return; }
        if (m.h >= 720 || cur) out.push({ w: m.w, h: m.h, best: m.best });
    });
    return out.sort((a, b) => b.w * b.h - a.w * a.h);
}
// The rates of the current size, highest first: { i: index of the mode, t: label }
function rates(o) {
    const c = o.modes[o.mode], out = [];
    o.modes.map((m, i) => ({ i: i, r: m.r, m: m })).filter(x => x.m.w === c.w && x.m.h === c.h).sort((a, b) => b.r - a.r)
        .forEach(x => {
            const t = hz(x.r), old = out.find(y => y.t === t);
            if (!old) out.push({ i: x.i, t: t });
            else if (x.i === o.mode) old.i = x.i;
        });
    return out;
}
function bestMode(o, w, h) {
    let b = -1;
    o.modes.forEach((m, i) => { if (m.w === w && m.h === h && (b < 0 || m.r > o.modes[b].r)) b = i; });
    return b;
}

// Size on the desktop
function box(o) {
    const m = o.modes[o.mode], turned = /90|270/.test(o.transform);
    return { x: o.x, y: o.y, w: Math.round((turned ? m.h : m.w) / o.scale), h: Math.round((turned ? m.w : m.h) / o.scale) };
}
function overlap(a, b) { return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h; }
function touch(a, b) {      // side by side with some of the edge in common, so the pointer gets across
    const v = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y), h = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x);
    return ((a.x + a.w === b.x || b.x + b.w === a.x) && v > 0) || ((a.y + a.h === b.y || b.y + b.h === a.y) && h > 0);
}
// The nearest place beside one of the others where it fits. Edges and middles line up when they are close
function snap(d, others) {
    if (others.length === 0) return { x: 0, y: 0 };
    const near = (v, list, r) => { let best = v; let bd = r; list.forEach(t => { const e = Math.abs(t - v); if (e < bd) { bd = e; best = t; } }); return Math.round(best); };
    const hold = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
    const cands = [];
    others.forEach(o => {
        const y0 = hold(d.y, o.y - d.h + 120, o.y + o.h - 120), x0 = hold(d.x, o.x - d.w + 120, o.x + o.w - 120);
        const y = near(y0, [o.y, o.y + o.h - d.h, o.y + (o.h - d.h) / 2], 140), x = near(x0, [o.x, o.x + o.w - d.w, o.x + (o.w - d.w) / 2], 140);
        cands.push({ x: o.x + o.w, y: y }, { x: o.x - d.w, y: y }, { x: x, y: o.y + o.h }, { x: x, y: o.y - d.h });
    });
    // Between the candidates there may be no room; the outer side of everything always has some
    const right = others.reduce((a, b) => a.x + a.w > b.x + b.w ? a : b);
    let best = { x: right.x + right.w, y: right.y }, bd = Infinity;
    cands.forEach(c => {
        const e = Math.hypot(c.x - d.x, c.y - d.y), b = { x: c.x, y: c.y, w: d.w, h: d.h };
        if (e < bd && !others.some(o => overlap(b, o))) { bd = e; best = c; }
    });
    return best;
}
// Brings every screen that is on into one connected whole starting at 0,0. "first" keeps its place, the rest give way
function settle(list, first) {
    const on = list.filter(o => o.on);
    if (on.length === 0) return list;
    const start = on.find(o => o.name === first) || on[0];
    const placed = [start], rest = on.filter(o => o !== start);
    const pos = {}; pos[start.name] = box(start);
    while (rest.length > 0) {
        const have = placed.map(o => pos[o.name]);
        const fits = o => { const b = box(o); return have.some(h => touch(b, h)) && !have.some(h => overlap(b, h)); };
        let i = rest.findIndex(fits);
        if (i >= 0) pos[rest[i].name] = box(rest[i]);
        else {
            i = 0;
            const b = box(rest[0]), p = snap(b, have);
            pos[rest[0].name] = { x: p.x, y: p.y, w: b.w, h: b.h };
        }
        placed.push(rest[i]);
        rest.splice(i, 1);
    }
    const mx = Math.min(...on.map(o => pos[o.name].x)), my = Math.min(...on.map(o => pos[o.name].y));
    return list.map(o => o.on ? Object.assign({}, o, { x: pos[o.name].x - mx, y: pos[o.name].y - my }) : o);
}
// After one screen changed size, the ones beyond it move along
function resized(list, was, name) {
    const a = box(was), n = list.find(o => o.name === name), b = box(n);
    return settle(list.map(o => {
        if (o.name === name || !o.on) return o;
        return Object.assign({}, o, { x: o.x >= a.x + a.w ? o.x + b.w - a.w : o.x, y: o.y >= a.y + a.h ? o.y + b.h - a.h : o.y });
    }), name);
}
// What has to be told to Niri: { name: { only what differs } }
function changes(base, now) {
    const out = {};
    let moved = false;
    now.forEach(n => {
        const o = base.find(b => b.name === n.name), c = {};
        if (!o) return;
        if (n.on !== o.on) c.on = n.on;
        if (n.on) {
            const fresh = !o.on;
            if (fresh || n.mode !== o.mode) c.mode = modeText(n.modes[n.mode]);
            if (fresh || n.scale !== o.scale) c.scale = n.scale;
            if (n.transform !== o.transform) c.transform = n.transform;
            if (n.vrr !== o.vrr) c.vrr = n.vrr;
            if (fresh || n.x !== o.x || n.y !== o.y) moved = true;
        }
        if (Object.keys(c).length > 0) out[n.name] = c;
    });
    // Once one has a fixed place they all need one, or Niri would arrange the rest its own way
    if (moved) now.filter(n => n.on).forEach(n => { out[n.name] = Object.assign(out[n.name] || {}, { x: n.x, y: n.y }); });
    return out;
}
