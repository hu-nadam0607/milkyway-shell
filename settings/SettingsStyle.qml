import QtQuick
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    readonly property var palettes: [
        { n: Tr.t("Milky Way"), a: "#C07BFF", b: "#7BA8FF" }, { n: Tr.t("Neptune"), a: "#5AA9FF", b: "#5FE0E6" }, { n: "Aurora", a: "#5FE3A1", b: "#7BC8FF" },
        { n: Tr.t("Sunlight"), a: "#FFC65C", b: "#FF8F5C" }, { n: "Mars", a: "#FF7E5F", b: "#FFB26B" }, { n: Tr.t("Rose nebula"), a: "#FF7EB6", b: "#B78CFF" }, { n: Tr.t("Moon"), a: "#C8D2E0", b: "#91A0B8" }
    ]
    function pick(a, b) { win.style.setAccent([String(a), String(b)]); }

    SetHead { bar: pg.bar; text: Tr.t("Theme and text") }
    SetChoice {
        bar: pg.bar; key: "scheme"; icon: Theme.wantLight ? "󰖙" : "󰖔"; title: Tr.t("Theme")
        sub: Prefs.o.scheme !== "auto" ? Tr.t("Stays this way when the wallpaper changes") : (Prefs.o.wpLight ? Tr.t("Follows the wallpaper, light right now") : Tr.t("Follows the wallpaper, dark right now"))
        options: [{ v: "auto", t: Tr.t("Auto") }, { v: "light", t: Tr.t("Light") }, { v: "dark", t: Tr.t("Dark") }]
    }
    SetChoice {
        bar: pg.bar; key: "fontStep"; icon: "󰛖"; title: Tr.t("Font size"); sub: Tr.t("In the whole shell")
        options: [{ v: -1, t: Tr.t("Smaller") }, { v: 0, t: Tr.t("Normal") }, { v: 1, t: Tr.t("Larger") }]
    }

    SetHead { bar: pg.bar; text: Tr.t("Accent colour") }
    SetRow {
        bar: pg.bar; icon: "󰸉"; title: Tr.t("Wallpaper colour"); clickable: true; on: !pg.bar.accentFixed
        sub: Tr.t("When off, your colour stays when the wallpaper changes")
        function flip() { if (pg.bar.accentFixed) pg.win.style.setAccent(["auto"]); else pg.pick(pg.bar.accentRaw, pg.bar.accent2Raw); }
        onClicked: flip()
        Toggle { bar: pg.bar; on: !pg.bar.accentFixed; anchors.verticalCenter: parent.verticalCenter; onToggled: parent.parent.flip() }
    }
    Rectangle {
        width: parent.width; height: 124; radius: 14; color: Theme.c("#10FFFFFF"); border.width: 1; border.color: Theme.c("#16FFFFFF")
        Row {
            x: 10; y: 12
            Repeater {
                model: pg.palettes
                Item {
                    id: sw
                    required property var modelData
                    readonly property bool sel: pg.bar.accentFixed && Qt.colorEqual(pg.bar.accentRaw, modelData.a)
                    width: (pg.width - 20) / pg.palettes.length; height: 62
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 36; height: 36; radius: 18
                        scale: sw.sel ? 1.08 : (sma.containsMouse ? 1.05 : 1)
                        Behavior on scale { NumberAnimation { duration: Theme.ms(180); easing.type: Easing.OutCubic } }
                        border.width: sw.sel ? 2 : 1; border.color: sw.sel ? Theme.c("#FFFFFF") : Theme.c("#44FFFFFF")
                        gradient: Gradient { GradientStop { position: 0; color: sw.modelData.a } GradientStop { position: 1; color: sw.modelData.b } }
                    }
                    Text {
                        font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; y: 42; text: sw.modelData.n
                        color: sw.sel ? Theme.c("#FFFFFF") : Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText
                    }
                    MouseArea { id: sma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pg.pick(sw.modelData.a, sw.modelData.b) }
                }
            }
        }
        // Custom hue: only the knob shows it while dragging, the desktop follows on release
        Rectangle {
            id: hue
            property real h: Math.max(0, pg.bar.accentRaw.hsvHue)
            property real drag: -1
            readonly property real cur: drag >= 0 ? drag : h
            x: 20; y: 92; width: parent.width - 40; height: 12; radius: 6
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.000; color: Qt.hsva(0.000, 0.62, 0.92, 1) }
                GradientStop { position: 0.167; color: Qt.hsva(0.167, 0.62, 0.92, 1) }
                GradientStop { position: 0.333; color: Qt.hsva(0.333, 0.62, 0.92, 1) }
                GradientStop { position: 0.500; color: Qt.hsva(0.500, 0.62, 0.92, 1) }
                GradientStop { position: 0.667; color: Qt.hsva(0.667, 0.62, 0.92, 1) }
                GradientStop { position: 0.833; color: Qt.hsva(0.833, 0.62, 0.92, 1) }
                GradientStop { position: 1.000; color: Qt.hsva(0.999, 0.62, 0.92, 1) }
            }
            Rectangle { x: hue.cur * hue.width - 10; y: -4; width: 20; height: 20; radius: 10; color: Qt.hsva(hue.cur, 0.62, 0.92, 1); border.width: 2; border.color: "#FFFFFF" }
            MouseArea {
                anchors.fill: parent; anchors.margins: -7
                cursorShape: Qt.PointingHandCursor; preventStealing: true
                function at(mx) { return Math.max(0, Math.min(0.999, (mx - 7) / hue.width)); }
                onPressed: m => hue.drag = at(m.x)
                onPositionChanged: m => hue.drag = at(m.x)
                onReleased: { const v = hue.drag; hue.drag = -1; pg.pick(Qt.hsva(v, 0.62, 0.92, 1), Qt.hsva((v + 0.089) % 1, 0.60, 0.90, 1)); }
                onCanceled: hue.drag = -1
            }
        }
    }

    SetHead { bar: pg.bar; text: Tr.t("Icons and cursor") }
    SetSwitch { bar: pg.bar; key: "ownIcons"; icon: "󰀻"; title: Tr.t("Milkyway icons"); sub: Tr.t("Programs and folders as planets, in the accent colour") }
    SetSwitch { bar: pg.bar; key: "ownCursor"; icon: "󰇀"; title: Tr.t("Milkyway cursor"); sub: Tr.t("Switched off, the earlier cursor comes back") }
}
