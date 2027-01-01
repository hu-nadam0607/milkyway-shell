import QtQuick
import qs.components
import qs.core

// A line of the Dashboard: starts the timer, and while it runs, holds, extends or ends it
Card {
    id: tc
    property var bar
    height: 46
    Row {
        x: 14; height: parent.height; spacing: 10
        OrbitDot { visible: Countdown.active; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; bar: tc.bar; part: Countdown.part; still: Countdown.paused }
        Glyph { visible: !Countdown.active; text: "󰔛"; color: tc.bar.accentColor }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Countdown.active ? Countdown.text : Tr.t("Timer")
            font.family: Theme.fontText; font.features: Theme.tnum; font.pixelSize: Countdown.active ? Theme.fsText + 4 : Theme.fsText; font.weight: Font.DemiBold
            color: Theme.c("#FFFFFF")
        }
        Text {
            visible: Countdown.active
            anchors.verticalCenter: parent.verticalCenter
            text: Countdown.paused ? Tr.t("Paused") : Tr.f("until %1", When.time(new Date(Prefs.o.timerEnd * 1000)))
            font.family: Theme.fontText; font.pixelSize: Theme.fsText; color: Theme.c("#9FB2C6")
        }
    }
    Row {
        anchors.right: parent.right; anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 7
        Repeater {
            model: Countdown.active ? 0 : [5, 10, 25]
            PillButton { required property int modelData; bar: tc.bar; text: Tr.f("%1 min", modelData); onClicked: Countdown.start(modelData) }
        }
        Rectangle { visible: !Countdown.active; width: 1; height: 20; anchors.verticalCenter: parent.verticalCenter; color: Theme.c("#22FFFFFF") }
        PillButton { visible: !Countdown.active; bar: tc.bar; text: "−"; onClicked: tc.own(-1) }
        Text {
            visible: !Countdown.active
            width: 52; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
            text: Tr.f("%1 min", Prefs.o.timerOwn); color: Theme.c("#FFFFFF")
            font.family: Theme.fontText; font.features: Theme.tnum; font.pixelSize: Theme.fsText
            WheelHandler { onWheel: e => tc.own(e.angleDelta.y > 0 ? 1 : -1) }
        }
        PillButton { visible: !Countdown.active; bar: tc.bar; text: "+"; onClicked: tc.own(1) }
        PillButton { visible: !Countdown.active; bar: tc.bar; main: true; text: Tr.t("Start"); onClicked: Countdown.start(Prefs.o.timerOwn) }
        PillButton { visible: Countdown.active; bar: tc.bar; text: "+" + Tr.f("%1 min", 5); onClicked: Countdown.add(5) }
        PillButton { visible: Countdown.active; bar: tc.bar; text: Countdown.paused ? Tr.t("Go on") : Tr.t("Pause"); onClicked: Countdown.paused ? Countdown.resume() : Countdown.pause() }
        PillButton { visible: Countdown.active; bar: tc.bar; text: Tr.t("Stop"); onClicked: Countdown.stop() }
    }
    // By fives once it is longer
    function own(by) { const v = Prefs.o.timerOwn, step = v + (by < 0 ? -1 : 0) >= 20 ? 5 : 1; Prefs.o.timerOwn = Math.max(1, Math.min(240, v + by * step)); }
}
