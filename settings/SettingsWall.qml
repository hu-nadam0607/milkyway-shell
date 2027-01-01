import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    property var folders: []
    spacing: 9
    function nameOf(path) { return path.split("/").pop().replace(/\.[^.]*$/, ""); }

    SetHead { bar: pg.bar; text: Tr.t("With the theme") }
    SetSwitch {
        bar: pg.bar; key: "wpPair"; icon: "󰔎"; title: Tr.t("One for light, one for dark")
        sub: Prefs.o.scheme === "auto" ? Tr.t("Only while the theme is set to Light or Dark; now it follows the wallpaper") : Tr.t("Changes when you switch the theme")
    }
    Repeater {
        model: Prefs.o.wpPair ? [{ k: "wpDay", i: "󰖙", t: Tr.t("For the light theme") }, { k: "wpNight", i: "󰖔", t: Tr.t("For the dark theme") }] : []
        SetRow {
            id: row
            required property var modelData
            readonly property string path: Prefs.o[modelData.k]
            readonly property string now: pg.bar.wallpaper ? pg.bar.wallpaper.current : ""
            bar: pg.bar; icon: modelData.i; title: modelData.t; on: path !== ""
            sub: path === "" ? Tr.t("Not chosen: put it up first, then press the button") : pg.nameOf(path)
            PillButton { visible: row.now !== "" && row.now !== row.path; bar: pg.bar; text: Tr.t("Use the current one"); onClicked: Prefs.o[row.modelData.k] = row.now }
            PillButton { visible: row.path !== ""; bar: pg.bar; text: "✕"; onClicked: Prefs.o[row.modelData.k] = "" }
        }
    }

    SetHead { bar: pg.bar; text: Tr.t("By itself") }
    SetFlow {
        bar: pg.bar; icon: "󰔛"; title: Tr.t("Another one"); value: Prefs.o.wpEvery
        options: [{ v: 0, t: Tr.t("Never") }, { v: 30, t: Tr.t("Every 30 minutes") }, { v: 60, t: Tr.t("Hourly") }, { v: 180, t: Tr.t("Every 3 hours") }, { v: 1440, t: Tr.t("Daily") }]
        onPicked: v => Prefs.o.wpEvery = v
    }
    SetFlow {
        visible: Prefs.o.wpEvery > 0 && pg.folders.length > 0
        bar: pg.bar; icon: "󰉋"; title: Tr.t("From where"); value: Prefs.o.wpFolder
        options: [{ v: "", t: Tr.t("All of them") }].concat(pg.folders.map(f => ({ v: f, t: f })))
        onPicked: v => Prefs.o.wpFolder = v
    }
    Text {
        visible: Prefs.o.wpEvery > 0
        font.family: Theme.fontText; width: parent.width; wrapMode: Text.WordWrap; color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText
        text: Tr.t("They come at random, and one you choose yourself stays as long too. The folders in Pictures/Wallpapers can be chosen here. It waits while game mode is on or a film plays in full screen.")
    }
    Process {
        running: true
        command: ["python3", Quickshell.shellPath("scripts/wallpapers.py"), "folders"]
        stdout: StdioCollector { onStreamFinished: { try { pg.folders = JSON.parse(this.text); } catch (e) {} } }
    }
}
