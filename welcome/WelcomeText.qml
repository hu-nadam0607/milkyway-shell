import QtQuick
import qs.core

// Everything the welcome screen says. If a shortcut changes in niri/modules/binds, change it here as well.
// In "keys", "L" and "R" are the mouse buttons.
QtObject {
    readonly property string title: Tr.t("Welcome to Milkyway-shell")
    readonly property string sub: Tr.t("Milkyway morphing shell, built on Niri.")
    readonly property var groups: [
        { icon: "󰀻", name: "Shell", rows: [
            { k: ["Mod", "Space"], d: Tr.t("Applications") },
            { k: ["Mod", "I"], d: Tr.t("Settings") },
            { k: ["Mod", "N"], d: Tr.t("Notifications") },
            { k: ["Mod", "Shift", "W"], d: Tr.t("Wallpapers") },
            { k: ["Mod", "P"], d: Tr.t("Power menu") } ] },
        { icon: "󰖲", name: Tr.t("Windows"), rows: [
            { k: ["Mod", "L"], mouse: true, d: Tr.t("Move") },
            { k: ["Mod", "R"], mouse: true, d: Tr.t("Resize") },
            { k: ["Mod", "F"], d: Tr.t("Maximise") },
            { k: ["Mod", "Shift", "F"], d: Tr.t("Full screen") },
            { k: ["Mod", "Q"], d: Tr.t("Close") } ] },
        { icon: "󰍹", name: Tr.t("Everyday"), rows: [
            { k: ["Mod", "T"], d: Tr.t("Terminal") },
            { k: ["Mod", "1 – 9"], d: Tr.t("Workspaces") },
            { k: ["Mod", "Shift", "1 – 9"], d: Tr.t("Take window along") },
            { k: ["Mod", "Shift", "S"], d: Tr.t("Screenshot area") },
            { k: ["Mod", "L"], d: Tr.t("Lock") } ] }
    ].slice(0, Paths.beside ? 1 : 3)      // next to a Niri configuration of their own only the first is ours
    readonly property string hint: Tr.t("Mod is the Windows key. Panels open with the mouse too, from the bar's icons. Every shortcut: Mod + F1.")
    readonly property string always: Tr.t("Show this every time I log in")
    readonly property string start: Tr.t("Get started")
    readonly property string left: Tr.t("left button")
    readonly property string right: Tr.t("right button")
}
