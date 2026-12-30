import QtQuick

// Everything the welcome screen says, in both languages. If a shortcut changes in niri/modules/binds,
// change it here as well. In "keys", "L" and "R" are the mouse buttons.
QtObject {
    id: t
    property string lang: "hu"
    readonly property var now: lang === "en" ? en : hu

    readonly property var hu: ({
        title: "Üdv a Milkyway-shellben",
        sub: "Néhány billentyű, és már otthon is vagy.",
        groups: [
            { icon: "󰀻", name: "Shell", rows: [
                { k: ["Mod", "Space"], d: "Alkalmazások" },
                { k: ["Mod", "I"], d: "Beállítások" },
                { k: ["Mod", "N"], d: "Értesítések" },
                { k: ["Mod", "Shift", "W"], d: "Háttérképek" },
                { k: ["Mod", "P"], d: "Kikapcsoló menü" } ] },
            { icon: "󰖲", name: "Ablakok", rows: [
                { k: ["Mod", "L"], mouse: true, d: "Mozgatás" },
                { k: ["Mod", "R"], mouse: true, d: "Méretezés" },
                { k: ["Mod", "F"], d: "Nagyítás" },
                { k: ["Mod", "Shift", "F"], d: "Teljes képernyő" },
                { k: ["Mod", "Q"], d: "Bezárás" } ] },
            { icon: "󰍹", name: "Mindennapok", rows: [
                { k: ["Mod", "T"], d: "Terminál" },
                { k: ["Mod", "1 – 9"], d: "Munkaterületek" },
                { k: ["Mod", "Shift", "1 – 9"], d: "Ablak átvitele" },
                { k: ["Mod", "Shift", "S"], d: "Képkivágás" },
                { k: ["Mod", "L"], d: "Zárolás" } ] }
        ],
        hint: "A Mod a Windows billentyű. A panelek egérrel is nyílnak: vidd a mutatót a sáv ikonjaira vagy az Islandre.",
        always: "Jelenjen meg minden bejelentkezéskor",
        start: "Kezdjük",
        left: "bal egér", right: "jobb egér"
    })
    readonly property var en: ({
        title: "Welcome to Milkyway-shell",
        sub: "A few keys, and you are at home.",
        groups: [
            { icon: "󰀻", name: "Shell", rows: [
                { k: ["Mod", "Space"], d: "Applications" },
                { k: ["Mod", "I"], d: "Settings" },
                { k: ["Mod", "N"], d: "Notifications" },
                { k: ["Mod", "Shift", "W"], d: "Wallpapers" },
                { k: ["Mod", "P"], d: "Power menu" } ] },
            { icon: "󰖲", name: "Windows", rows: [
                { k: ["Mod", "L"], mouse: true, d: "Move" },
                { k: ["Mod", "R"], mouse: true, d: "Resize" },
                { k: ["Mod", "F"], d: "Maximise" },
                { k: ["Mod", "Shift", "F"], d: "Full screen" },
                { k: ["Mod", "Q"], d: "Close" } ] },
            { icon: "󰍹", name: "Everyday", rows: [
                { k: ["Mod", "T"], d: "Terminal" },
                { k: ["Mod", "1 – 9"], d: "Workspaces" },
                { k: ["Mod", "Shift", "1 – 9"], d: "Take window along" },
                { k: ["Mod", "Shift", "S"], d: "Screenshot area" },
                { k: ["Mod", "L"], d: "Lock" } ] }
        ],
        hint: "Mod is the Windows key. Panels open with the mouse too: move the pointer onto the bar's icons or the Island.",
        always: "Show this every time I log in",
        start: "Get started",
        left: "left button", right: "right button"
    })
}
