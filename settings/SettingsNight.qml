import QtQuick
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    SetRow {
        bar: pg.bar; icon: "󰖔"; title: "Night Shift"; clickable: true; on: Night.on
        sub: Night.error !== "" ? Night.error : (Night.on ? Tr.t("On, ") + Prefs.o.nightK + " K" : Tr.t("Switched off"))
            + (Night.end !== "" ? "  •  " + Tr.f("turns off at %1", Night.end) : Night.start !== "" ? "  •  " + Tr.f("turns on at %1", Night.start) : "")
        onClicked: Night.toggle()
        Toggle { bar: pg.bar; on: Night.on; anchors.verticalCenter: parent.verticalCenter; onToggled: Night.toggle() }
    }

    SetHead { bar: pg.bar; text: Tr.t("Colour temperature") }
    Rectangle {
        id: card
        readonly property int lo: 2500
        readonly property int hi: 6500
        width: parent.width; height: 118; radius: 14; color: Theme.c("#10FFFFFF"); border.width: 1; border.color: Theme.c("#16FFFFFF")
        Text { font.family: Theme.fontText; x: 20; y: 12; text: Prefs.o.nightK + " K"; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsDisplay; font.weight: Font.Bold }
        Text {
            font.family: Theme.fontText; anchors.right: parent.right; anchors.rightMargin: 20; y: 17
            text: Tr.t("You see the effect while dragging, even when it is off"); color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText
        }
        Rectangle {
            id: strip
            x: 20; y: 51; width: parent.width - 40; height: 12; radius: 6
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#FF9A3C" }
                GradientStop { position: 0.5; color: "#FFD9B0" }
                GradientStop { position: 1; color: "#F4F6FF" }
            }
            Rectangle {
                x: (Prefs.o.nightK - card.lo) / (card.hi - card.lo) * strip.width - 10; y: -4
                width: 20; height: 20; radius: 10; color: "#FFFFFF"; border.width: 3; border.color: pg.bar.accentColor
            }
            MouseArea {
                anchors.fill: parent; anchors.margins: -8
                cursorShape: Qt.PointingHandCursor; preventStealing: true
                function at(mx) { const f = Math.max(0, Math.min(1, (mx - 8) / strip.width)); Night.setKelvin(Math.round((card.lo + f * (card.hi - card.lo)) / 50) * 50); }
                onPressed: m => at(m.x)
                onPositionChanged: m => at(m.x)
            }
        }
        Row {
            x: 20; y: 78; spacing: 7
            Repeater {
                model: [{ v: 2700, t: Tr.t("Candle") }, { v: 3400, t: Tr.t("Warm") }, { v: 4500, t: Tr.t("Night") }, { v: 5500, t: Tr.t("Mild") }]
                PillButton { required property var modelData; bar: pg.bar; text: modelData.t; lit: Prefs.o.nightK === modelData.v; onClicked: Night.setKelvin(modelData.v) }
            }
        }
    }

    SetHead { bar: pg.bar; text: Tr.t("Schedule") }
    SetTimes { bar: pg.bar; name: "night" }
}
