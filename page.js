"use strict";
{
const $ = s => document.querySelector(s), root = document.documentElement;
const keep = (k, v) => { try { localStorage.setItem(k, v); } catch (e) {} };
const kept = k => { try { return localStorage.getItem(k); } catch (e) { return null; } };
const walls = [["galaxy", "Galaxy", "Galaxis"], ["lake", "Lake", "Tó"], ["rings", "Rings", "Gyűrűk"], ["dunes", "Dunes", "Dűnék"], ["clouds", "Clouds", "Felhők"], ["mist", "Mist", "Köd"]];
const parts = [
    ["dashboard", "Island", "Sziget", "The pill in the middle opens into a calendar, music, performance and weather, and shows what is going on: a timer, a recording, a file being copied.", "A középső sáv naptárrá, zenelejátszóvá, teljesítmény- és időjárás-kijelzővé nyílik, és mutatja, ami éppen történik: időzítőt, felvételt, fájlmásolást."],
    ["wallpapers", "Wallpapers", "Háttérképek", "Browse pictures and moving ones. The colours of the shell change with the one you choose, and by theme or time of day if you like.", "Képek és mozgó háttérképek között lapozhatsz. A shell színei a választottal együtt váltanak, ha kéred, téma vagy napszak szerint is."],
    ["light", "Light and dark", "Világos és sötét", "With a light wallpaper the whole shell turns light. You can also fix it to one or the other.", "Világos háttérképnél az egész shell világosra vált. Rögzítheted is az egyikre."],
    ["notifications", "Notifications", "Értesítések", "In piles by program, with their buttons. Do not disturb goes on for an hour or on a schedule.", "Programonként kötegelve, a saját gombjaikkal. A „Ne zavarjanak” egy órára vagy időrend szerint is bekapcsolható."],
    ["settings", "Settings", "Beállítások", "Network, Bluetooth, sound, screens, keyboard, mouse, colours and default programs in one place, with Mod+I.", "Hálózat, Bluetooth, hang, képernyők, billentyűzet, egér, színek és alapértelmezett programok egy helyen, a Mod+I-vel."],
    ["overview", "Overview", "Áttekintés", "Tap Super to see every workspace at once.", "A Super lenyomására egyszerre látod az összes munkaterületet."],
    ["lock", "Lock screen", "Zárolás", "Weather, music, devices and notifications stay in sight while the computer is locked.", "Zárolt gépen is látod az időjárást, a zenét, az eszközeidet és az értesítéseket."],
    ["login", "Login screen", "Belépés", "Optional and off by default: a login screen in the same look, with the wallpaper you used last.", "Választható, alapból kikapcsolva: belépőképernyő ugyanebben a stílusban, a legutóbbi háttérképeddel."]
];
let hu = (kept("lang") || (navigator.language || "").slice(0, 2)) === "hu", part = 0;

// --- Wallpaper ---
const strip = $("#strip"), sky = $("#sky");
strip.innerHTML = walls.map(([id]) => `<button data-w="${id}" style="background-image:url(img/thumb-${id}.webp)"></button>`).join("");
function wall(id) {
    root.dataset.wall = id;
    for (const b of strip.children) b.setAttribute("aria-pressed", b.dataset.w === id);
    $("meta[name=theme-color]").content = getComputedStyle(root).getPropertyValue("--shell").trim();
    const pic = new Image();
    pic.onload = () => {
        if (root.dataset.wall !== id) return;
        const i = document.createElement("i"), old = [...sky.children];
        i.style.backgroundImage = `url(${pic.src})`;
        i.style.opacity = old.length ? 0 : 1;
        sky.append(i); i.offsetWidth; i.style.opacity = 1;
        setTimeout(() => old.forEach(o => o.remove()), 750);
    };
    pic.src = `img/wall-${id}.webp`;
}
strip.onclick = e => { const b = e.target.closest("button"); if (b) { wall(b.dataset.w); keep("wall", b.dataset.w); } };

// --- Parts ---
const tabs = $("#tabs");
tabs.innerHTML = parts.map((p, i) => `<button role="tab" id="tab${i}" aria-controls="view"></button>`).join("");
function show(i) {
    part = i;
    [...tabs.children].forEach((b, n) => { b.setAttribute("aria-selected", n === i); b.tabIndex = n === i ? 0 : -1; b.textContent = parts[n][hu ? 2 : 1]; });
    const p = parts[i];
    $("#shot").src = `img/${p[0]}.webp`; $("#shot").alt = p[hu ? 2 : 1];
    $("#cap").textContent = p[hu ? 4 : 3]; $("#view").setAttribute("aria-labelledby", "tab" + i);
}
tabs.onclick = e => { const i = [...tabs.children].indexOf(e.target.closest("button")); if (i >= 0) show(i); };
tabs.onkeydown = e => {
    const d = { ArrowDown: 1, ArrowRight: 1, ArrowUp: -1, ArrowLeft: -1 }[e.key];
    if (d) { e.preventDefault(); show((part + d + parts.length) % parts.length); tabs.children[part].focus(); }
};

// --- Island ---
const isle = $(".isle");
function open(on) { isle.classList.toggle("open", on); $("#isle").setAttribute("aria-expanded", on); $("#drop").inert = !on; }
$("#isle").onclick = () => open(!isle.classList.contains("open"));
addEventListener("click", e => { if (!isle.contains(e.target)) open(false); });
addEventListener("keydown", e => { if (e.key === "Escape") open(false); });
function tick() {
    const d = new Date(), l = hu ? "hu" : "en-GB", t = d.toLocaleTimeString(l, { hour: "2-digit", minute: "2-digit" });
    $("#clock").textContent = $("#bigclock").textContent = t;
    $("#day").textContent = d.toLocaleDateString(l, { weekday: "long", year: "numeric", month: "long", day: "numeric" });
    clearTimeout(tick.id); tick.id = setTimeout(tick, 60000 - d % 60000 + 50);
}

// --- Language: the page is written in English, the Hungarian is next to it ---
const said = [...document.querySelectorAll("[data-hu]")].map(el => [el, el.textContent]), labels = [...document.querySelectorAll("[data-hu-aria-label]")].map(el => [el, el.getAttribute("aria-label")]);
function speak() {
    root.lang = hu ? "hu" : "en";
    for (const [el, en] of said) el.textContent = hu ? el.dataset.hu : en;
    for (const [el, en] of labels) el.setAttribute("aria-label", hu ? el.dataset.huAriaLabel : en);
    for (const b of strip.children) { const w = walls.find(w => w[0] === b.dataset.w); b.setAttribute("aria-label", w[hu ? 2 : 1]); b.title = w[hu ? 2 : 1]; }
    for (const b of document.querySelectorAll(".copy")) b.textContent = hu ? "Másolás" : "Copy";
    $("#lang").textContent = hu ? "EN" : "HU"; $("#lang").setAttribute("aria-label", hu ? "In English" : "Magyarul");
    $("#guide").href = "https://github.com/hu-nadam0607/milkyway-shell/blob/main/docs/" + (hu ? "TELEPITES.md" : "INSTALL.md");
    show(part); tick();
}
$("#lang").onclick = () => { hu = !hu; keep("lang", hu ? "hu" : "en"); speak(); };

for (const b of document.querySelectorAll(".copy")) b.onclick = async () => {
    const code = b.parentElement.querySelector("code");
    try { await navigator.clipboard.writeText(code.textContent); b.textContent = hu ? "Másolva" : "Copied"; }
    catch (e) { getSelection().selectAllChildren(code); b.textContent = hu ? "Kijelölve" : "Selected"; }
    setTimeout(() => b.textContent = hu ? "Másolás" : "Copy", 1600);
};
speak(); wall(root.dataset.wall);
}
