import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.core

// System and versions, asked once when the page opens
Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    property var info: []
    property string built: ""
    spacing: 9

    Process {
        running: true
        command: ["python3", Quickshell.shellPath("scripts/about.py")]
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(this.text); pg.info = d.rows; pg.built = Tr.t("Last changed: ") + When.plain(new Date(d.last * 1000)); } catch (e) {} } }
    }

    Item {
        width: parent.width; height: 104
        GalaxyIcon {
            id: gal; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 84; height: 84; c1: pg.bar.accentColor; c2: pg.bar.accent2Color
            lively: galHover.hovered
            HoverHandler { id: galHover }
        }
        Column {
            anchors.left: gal.right; anchors.leftMargin: 22; anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Text { font.family: Theme.fontText; text: "milkyway-shell"; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsDisplay; font.weight: Font.Bold }
            Text { font.family: Theme.fontText; text: Tr.t("Milkyway morphing shell, built on Niri."); color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText }
            Text { font.family: Theme.fontText; text: pg.built; color: pg.bar.accent2Color; font.pixelSize: Theme.fsText }
        }
        PillButton {
            id: copy
            property bool done: false
            anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter
            bar: pg.bar; lit: done; text: done ? Tr.t("Copied") : Tr.t("Copy")
            onClicked: { Quickshell.clipboardText = pg.info.map(r => r.label + ": " + r.value).join("\n"); done = true; back.restart(); }
            Timer { id: back; interval: 1600; onTriggered: copy.done = false }
        }
    }
    // Only asks when told to, and only tells: updating is left to "milkyway update"
    SetRow {
        id: up
        property var news: ({ state: "" })
        readonly property bool fresh: news.state === "new"
        bar: pg.bar; icon: fresh ? "󰚰" : "󰑓"; on: fresh
        title: ask.running ? Tr.t("Looking for a new version…") : ({
            "same": Tr.t("This is the latest version"), "new": Tr.f("Update available, new changes: %1", news.count),
            "offline": Tr.t("GitHub can't be reached right now"), "none": Tr.t("This copy didn't come from GitHub")
        })[news.state] || Tr.t("New version")
        sub: fresh ? Tr.t("In a terminal: milkyway update") : (news.state === "offline" ? Tr.t("Check the connection and try again") : (news.state === "none" ? Tr.t("So there is no telling whether there is a newer one") : Tr.t("Only asks when you tell it to")))
        PillButton { anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; main: true; text: Tr.t("Check for updates"); onClicked: ask.running = true }
        Process {
            id: ask
            command: ["python3", Quickshell.shellPath("scripts/news.py")]
            stdout: StdioCollector { onStreamFinished: { try { up.news = JSON.parse(this.text); } catch (e) { up.news = { state: "offline" }; } } }
        }
    }
    Repeater {
        model: up.fresh ? up.news.titles : []
        Text {
            required property string modelData; width: pg.width; leftPadding: 56; elide: Text.ElideRight; textFormat: Text.PlainText
            font.family: Theme.fontText; font.pixelSize: Theme.fsText; color: Theme.c("#C6D3E2"); text: "✦  " + modelData
        }
    }
    Grid {
        columns: 2; spacing: 9
        Repeater {
            model: pg.info
            SetRow {
                required property var modelData
                width: (pg.width - 9) / 2
                bar: pg.bar
                icon: String.fromCodePoint(modelData.icon); title: modelData.value; sub: modelData.label
            }
        }
    }
}
