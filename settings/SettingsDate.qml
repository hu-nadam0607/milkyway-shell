import QtQuick
import Quickshell
import qs.components
import qs.core

// How dates and times are written (core/When.qml). Bar, island, lock screen and settings all follow.
Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9
    SystemClock { id: clock; precision: SystemClock.Minutes }

    // A tall row with its choices below the text
    component Wide: Item {
        id: wide
        property alias icon: row.icon
        property alias title: row.title
        property alias sub: row.sub
        property var options: []
        property var isLit: v => false
        signal picked(var v)
        width: parent.width; height: 92
        SetRow { id: row; height: 92; bar: pg.bar; planetTop: true }
        Row {
            x: 56; y: 54; spacing: 7
            Repeater {
                model: wide.options
                PillButton { required property var modelData; bar: pg.bar; text: modelData.t; lit: wide.isLit(modelData.v); onClicked: wide.picked(modelData.v) }
            }
        }
    }

    Column {
        width: parent.width
        bottomPadding: 6
        Text { font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; text: When.time(clock.date); color: Theme.c("#FFFFFF"); font.pixelSize: 40; font.weight: Font.Bold }
        Text {
            font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; text: When.date(clock.date); color: pg.bar.accentColor
            font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
        }
    }

    SetHead { bar: pg.bar; text: Tr.t("Time") }
    SetChoice {
        bar: pg.bar; key: "hour12"; icon: "󰥔"; title: Tr.t("Clock"); sub: Tr.t("On the bar, in the island and on the lock screen")
        options: [{ v: false, t: Tr.t("24 hour") }, { v: true, t: Tr.t("12 hour") }]
    }

    SetHead { bar: pg.bar; text: Tr.t("Date") }
    Wide {
        icon: "󰃭"; title: Tr.t("Order"); sub: Tr.t("By language: year first in Hungarian, month first in English")
        options: [{ v: "auto", t: Tr.t("By language") }, { v: "ymd", t: Tr.t("Year, month, day") }, { v: "dmy", t: Tr.t("Day, month, year") }, { v: "mdy", t: Tr.t("Month, day, year") }]
        isLit: v => Prefs.o.dateOrder === v
        onPicked: v => Prefs.o.dateOrder = v
    }
    SetChoice { bar: pg.bar; key: "dateNames"; icon: "󰸗"; title: Tr.t("Month"); sub: Tr.t("Written out or as a number"); options: [{ v: true, t: Tr.t("Name") }, { v: false, t: Tr.t("Number") }] }
    SetSwitch { bar: pg.bar; key: "dateDay"; icon: "󰃶"; title: Tr.t("Day of the week"); sub: Tr.t("Next to the date") }
    Wide {
        icon: "󱂩"; title: Tr.t("Date in the closed island"); sub: Tr.t("Next to the clock, with the month cut short; the short one also leaves out the year")
        options: [{ v: 0, t: Tr.t("None") }, { v: 1, t: Tr.t("Short") }, { v: 2, t: Tr.t("Full") }]
        isLit: v => (!Prefs.o.clockDate ? 0 : Prefs.o.clockLong ? 2 : 1) === v
        onPicked: v => { if (v > 0) Prefs.o.clockLong = v === 2; Prefs.o.clockDate = v > 0; }
    }
}
