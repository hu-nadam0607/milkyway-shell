pragma Singleton
import QtQuick
import Quickshell
import qs.core

// What the launcher offers after typing ">". "keys" are the words that find a command.
Singleton {
    function ipc(fn) { return "quickshell ipc -p '" + Quickshell.shellPath("shell.qml") + "' call milkyway " + fn; }

    // Second step of "> scheme"
    readonly property var schemes: [
        { name: "Light", desc: Tr.t("Light theme"), glyph: "󰖙", keys: "light vilagos világos", scheme: "light" },
        { name: "Dark", desc: Tr.t("Dark theme"), glyph: "󰖔", keys: "dark sotet sötét", scheme: "dark" },
        { name: "Auto", desc: Tr.t("Follows the wallpaper"), glyph: "󰔎", keys: "auto automata", scheme: "auto" }
    ].map(s => s.scheme === Prefs.o.scheme ? Object.assign(s, { desc: Tr.t("Currently in use") }) : s)

    // Second step of "> timer": what is typed after it, or a few to choose from
    function timers(rest) {
        const go = m => ({ name: Tr.f("%1 min", m), desc: Tr.t("Start the timer"), glyph: "󰔛", timer: m });
        const t = rest.match(/^(\d{1,2}):(\d{2})$/), n = rest.match(/^(\d{1,4})/);
        if (t || n) { const m = t ? t[1] * 60 + Number(t[2]) : Number(n[1]); return m > 0 && m <= 1440 ? [go(m)] : []; }
        const now = !Countdown.active ? [] : [
            { name: Countdown.paused ? Tr.t("Go on") : Tr.t("Pause"), desc: Tr.t("Timer"), glyph: Countdown.paused ? "󰐊" : "󰏤", timerDo: Countdown.paused ? "resume" : "pause" },
            { name: Tr.t("Stop"), desc: Tr.t("Timer"), glyph: "󰓛", timerDo: "stop" }];
        return now.concat([5, 10, 25].map(go));
    }

    readonly property var list: [
        { name: "Settings", desc: Tr.t("Wi-Fi, Bluetooth, sound and appearance (Mod+I)"), glyph: "󰒓", keys: "settings beallitasok beállítások", cmd: ipc("toggleSettings") },
        { name: "Wallpaper", desc: Tr.t("Open the wallpaper picker (Mod+Shift+W)"), glyph: "󰸉", keys: "wallpaper hatterkep háttérkép", cmd: ipc("toggleWallpapers") },
        { name: "Scheme", desc: Tr.t("Light or dark theme, or automatic"), glyph: "󰔎", keys: "scheme theme tema téma", fill: "> scheme " },
        { name: "Random", desc: Tr.t("Set a random wallpaper"), glyph: "󰒝", keys: "random veletlen véletlen", cmd: ipc("randomWallpaper") },
        { name: "Overview", desc: Tr.t("Every workspace at a glance (tap Super)"), glyph: "󰕰", keys: "overview workspaces attekintes áttekintés attekinto áttekintő munkateruletek munkaterületek", cmd: "niri msg action open-overview" },
        { name: "Clipboard", desc: Tr.t("Clipboard history (Mod+C)"), glyph: "󰆒", keys: "clipboard vagolap vágólap masolas másolás", cmd: ipc("toggleClipboard") },
        { name: "Emoji", desc: Tr.t("Emoji picker (Mod+S)"), glyph: "󰇵", keys: "emoji smiley szmajli szmájli hangulatjel", cmd: ipc("toggleEmoji") },
        { name: "Colour", desc: Tr.t("Pick a colour off the screen"), glyph: "󰈊", keys: "colour color picker szin szín szinpipetta színpipetta pipetta", cmd: ipc("pickColor") },
        { name: "Text", desc: Tr.t("Read the text of an area of the screen"), glyph: "󱄽", keys: "text ocr read szoveg szöveg kiolvasas kiolvasás", cmd: ipc("readText") },
        { name: "Draw", desc: Tr.t("Draw on a screenshot of an area"), glyph: "󰏫", keys: "draw annotate rajz rajzolas rajzolás kitakaras kitakarás", cmd: ipc("screenshotDraw") },
        { name: "Timer", desc: Tr.t("Counts down on the island, e.g. > timer 15"), glyph: "󰔛", keys: "timer countdown idozito időzítő visszaszamlalo visszaszámláló", fill: "> timer " },
        { name: "Shortcuts", desc: Tr.t("Every shortcut (Mod+F1)"), glyph: "󰌌", keys: "shortcuts keys gyorsbillentyuk gyorsbillentyűk billentyuk billentyűk help sugo súgó", cmd: ipc("toggleShortcuts") },
        { name: "Welcome", desc: Tr.t("Welcome screen with the main shortcuts"), glyph: "󰋗", keys: "welcome udvozlo üdvözlő kezdes kezdés", cmd: ipc("openWelcome") },
        { name: "Lock", desc: Tr.t("Lock the screen (Mod+L)"), glyph: "󰌾", keys: "lock zarolas zárolás", cmd: "setsid -f '" + Quickshell.shellDir + "/lock.sh'" },
        { name: "Sleep", desc: Tr.t("Put the computer to sleep"), glyph: "󰤄", keys: "sleep suspend alvas alvás altatas altatás felfuggesztes felfüggesztés", cmd: "systemctl suspend" },
        { name: "Awake", desc: Tr.t("No dimming or locking by itself, until switched off"), glyph: "󰅶", keys: "awake caffeine ebren ébren tartas tartás koffein", cmd: ipc("toggleAwake") },
        { name: "Logout", desc: Tr.t("Log out"), glyph: "󰍃", keys: "logout kijelentkezes kijelentkezés", cmd: "'" + Quickshell.shellDir + "/bin/milkyway' logout" },
        { name: "Restart", desc: Tr.t("Restart the computer"), glyph: "󰜉", keys: "restart reboot ujrainditas újraindítás", cmd: "systemctl reboot" },
        { name: "Poweroff", desc: Tr.t("Shut down the computer"), glyph: "󰐥", keys: "poweroff shutdown leallitas leállítás kikapcsolas kikapcsolás", cmd: "systemctl poweroff" }
    ]
}
