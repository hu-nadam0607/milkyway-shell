pragma Singleton
import QtQuick
import Quickshell
import qs.core

// What the launcher offers after typing ">". "keys" are the words that find a command.
Singleton {
    function ipc(fn) { return "quickshell ipc -p '" + Quickshell.shellPath("shell.qml") + "' call milkyway " + fn; }

    // Second step of "> scheme"
    readonly property var schemes: [
        { name: "Light", desc: Tr.t("Világos téma"), glyph: "󰖙", keys: "light vilagos világos", scheme: "light" },
        { name: "Dark", desc: Tr.t("Sötét téma"), glyph: "󰖔", keys: "dark sotet sötét", scheme: "dark" },
        { name: "Auto", desc: Tr.t("A háttérképhez igazodik"), glyph: "󰔎", keys: "auto automata", scheme: "auto" }
    ].map(s => s.scheme === Prefs.o.scheme ? Object.assign(s, { desc: Tr.t("Most ez van beállítva") }) : s)

    readonly property var list: [
        { name: "Settings", desc: Tr.t("Wi-Fi, Bluetooth, Hang és Megjelenés (Mod+I)"), glyph: "󰒓", keys: "settings beallitasok beállítások", cmd: ipc("toggleSettings") },
        { name: "Wallpaper", desc: Tr.t("Háttérképválasztó megnyitása (Mod+Shift+W)"), glyph: "󰸉", keys: "wallpaper hatterkep háttérkép", cmd: ipc("toggleWallpapers") },
        { name: "Scheme", desc: Tr.t("Világos vagy sötét téma, vagy automata"), glyph: "󰔎", keys: "scheme theme tema téma", fill: "> scheme " },
        { name: "Random", desc: Tr.t("Véletlenszerű háttérkép beállítása"), glyph: "󰒝", keys: "random veletlen véletlen", cmd: ipc("randomWallpaper") },
        { name: "Clipboard", desc: Tr.t("Vágólap-előzmények (Mod+C)"), glyph: "󰆒", keys: "clipboard vagolap vágólap masolas másolás", cmd: ipc("toggleClipboard") },
        { name: "Shortcuts", desc: Tr.t("Minden gyorsbillentyű (Mod+F1)"), glyph: "󰌌", keys: "shortcuts keys gyorsbillentyuk gyorsbillentyűk billentyuk billentyűk help sugo súgó", cmd: ipc("toggleShortcuts") },
        { name: "Welcome", desc: Tr.t("Üdvözlőképernyő a fő billentyűkkel"), glyph: "󰋗", keys: "welcome udvozlo üdvözlő kezdes kezdés", cmd: ipc("openWelcome") },
        { name: "Lock", desc: Tr.t("Képernyő zárolása (Mod+L)"), glyph: "󰌾", keys: "lock zarolas zárolás", cmd: "setsid -f '" + Quickshell.shellDir + "/lock.sh'" },
        { name: "Logout", desc: Tr.t("Kijelentkezés"), glyph: "󰍃", keys: "logout kijelentkezes kijelentkezés", cmd: "niri msg action quit --skip-confirmation || loginctl terminate-session \"$XDG_SESSION_ID\"" },
        { name: "Restart", desc: Tr.t("Számítógép újraindítása"), glyph: "󰜉", keys: "restart reboot ujrainditas újraindítás", cmd: "systemctl reboot" },
        { name: "Poweroff", desc: Tr.t("Számítógép leállítása"), glyph: "󰐥", keys: "poweroff shutdown leallitas leállítás kikapcsolas kikapcsolás", cmd: "systemctl poweroff" }
    ]
}
