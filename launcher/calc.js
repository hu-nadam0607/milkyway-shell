.pragma library
// The calculator of the launcher. Reads the sum itself, piece by piece, so nothing that is typed is ever run as code.
//   sum("12,5*(3+4)") -> 87.5; null when it isn't a sum (or not a finished one yet)

const FUNCS = {
    sqrt: Math.sqrt, "gyök": Math.sqrt, gyok: Math.sqrt, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil,
    ln: Math.log, log: Math.log10, exp: Math.exp,
    sin: x => Math.sin(x * Math.PI / 180), cos: x => Math.cos(x * Math.PI / 180), tan: x => Math.tan(x * Math.PI / 180)      // in degrees
};
const NAMES = { pi: Math.PI, "π": Math.PI, e: Math.E };
const MAX = 200;                    // characters; more than that is a pasted text

function pieces(s) {
    const out = [], re = /\s*(?:(\d{1,3}(?: \d{3})+(?:[.,]\d+)?|\d+(?:[.,]\d+)?|[.,]\d+)|([a-zöπ]+)|(\*\*|[-+*\/^()%√]))/y;
    s = s.toLowerCase().replace(/[×·]/g, "*").replace(/[÷:]/g, "/").replace(/[−–]/g, "-").replace(/\u00a0|\u202f/g, " ").trim();
    while (re.lastIndex < s.length) {
        const m = re.exec(s);
        if (!m) return null;
        if (m[1]) out.push({ n: Number(m[1].replace(/ /g, "").replace(",", ".")) });
        else if (m[2]) out.push({ w: m[2] });
        else out.push({ o: m[3] === "**" ? "^" : m[3] });
    }
    return out;
}

function sum(text) {
    const forced = text.trim().startsWith("="), s = forced ? text.trim().slice(1) : text;
    if (s.length > MAX || !/[\dπ]|pi/i.test(s)) return null;
    const p = pieces(s);
    // A bare number is no question, and neither is a word with a number in it
    if (!p || p.length < (forced ? 1 : 2)) return null;
    let i = 0;
    const is = o => i < p.length && p[i].o === o;
    const fail = () => { throw 0; };

    // Every step gives { v, pct }: 10% on its own is 0.1, but 200 + 10% is 220
    function add() {
        let a = mul();
        while (is("+") || is("-")) {
            const sign = p[i++].o === "+" ? 1 : -1, b = mul();
            a = { v: a.v + sign * (b.pct && !a.pct ? a.v * b.v : b.v), pct: a.pct && b.pct };
        }
        return a;
    }
    function mul() {
        let a = neg();
        for (;;) {
            if (is("*")) { i++; a = { v: a.v * neg().v }; }
            else if (is("/")) { i++; a = { v: a.v / neg().v }; }
            else if (i < p.length && (p[i].w || p[i].o === "(" || p[i].o === "√")) a = { v: a.v * neg().v };       // 2(3+4), 2pi
            else return a;
        }
    }
    function neg() {
        if (is("-")) { i++; const a = neg(); return { v: -a.v, pct: a.pct }; }
        if (is("+")) { i++; return neg(); }
        return pow();
    }
    function pow() {
        const a = post();
        if (!is("^")) return a;
        i++;
        return { v: Math.pow(a.v, neg().v) };
    }
    function post() {
        let a = { v: one() };
        while (is("%")) { i++; a = { v: a.v / 100, pct: true }; }
        return a;
    }
    function one() {
        const t = p[i++];
        if (!t) fail();
        if (t.n !== undefined) return t.n;
        if (t.o === "(") { const v = add().v; if (!is(")")) fail(); i++; return v; }
        if (t.o === "√") return Math.sqrt(one());
        if (t.w && NAMES[t.w] !== undefined) return NAMES[t.w];
        if (t.w && FUNCS[t.w] && is("(")) return FUNCS[t.w](one());
        fail();
    }
    try {
        const v = add().v;
        if (i < p.length || !isFinite(v)) return null;
        return Math.abs(v) < 1e-14 ? 0 : Number(v.toPrecision(12));          // 0.1 + 0.2 is 0.3
    } catch (e) { return null; }
}

// For reading: groups of three and the decimal sign of the language. For copying: without the groups.
function show(v, comma, groups) {
    let s = String(v);
    if (s.includes("e")) return s.replace(".", comma);
    let [whole, rest] = s.split(".");
    if (groups && whole.replace("-", "").length > 4) whole = whole.replace(/\B(?=(\d{3})+$)/g, "\u202f");
    return rest ? whole + comma + rest : whole;
}
