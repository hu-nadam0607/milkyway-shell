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
            + (Prefs.o.nightAuto && Prefs.o.nightFrom !== Prefs.o.nightTo ? "  •  " + (Night.on ? Tr.f("turns off at %1", Night.hhmm(Prefs.o.nightTo)) : Tr.f("turns on at %1", Night.hhmm(Prefs.o.nightFrom))) : "")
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
    SetSwitch { bar: pg.bar; key: "nightAuto"; icon: "󰔛"; title: Tr.t("Turn on and off automatically"); sub: Tr.t("You can still switch by hand; it stays that way until the next time"); on: val }
    Repeater {
        model: Prefs.o.nightAuto ? [{ k: "nightFrom", i: "󰖔", t: Tr.t("Turn on") }, { k: "nightTo", i: "󰖙", t: Tr.t("Power") }] : []
        SetRow {
            id: tr
            required property var modelData
            readonly property int val: Prefs.o[modelData.k]
            function put(m) { Prefs.o[modelData.k] = (m + 1440) % 1440; }
            bar: pg.bar; icon: modelData.i; title: modelData.t; sub: Tr.t("In steps of 15 minutes")
            PillButton { anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; text: "−"; onClicked: tr.put(tr.val - 15) }
            VolumeSlider {
                width: 220; anchors.verticalCenter: parent.verticalCenter
                value: Math.round(tr.val / 15); maxValue: 95; accentColor: pg.bar.accentColor
                onMoved: p => tr.put(p * 15)
            }
            PillButton { anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; text: "+"; onClicked: tr.put(tr.val + 15) }
            Text {
                font.family: Theme.fontText; width: When.half ? 72 : 48; anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight; text: Night.hhmm(tr.val); color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText
                font.weight: Font.DemiBold
            }
        }
    }
    Text {
        font.family: Theme.fontText; visible: Prefs.o.nightAuto && Prefs.o.nightFrom === Prefs.o.nightTo
        text: Tr.t("Both times are the same, so the schedule does nothing now."); color: Theme.c("#FFD166"); font.pixelSize: Theme.fsText
    }
}
