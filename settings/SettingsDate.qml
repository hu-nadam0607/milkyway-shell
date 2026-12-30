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
        Text { font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; text: When.date(clock.date); color: pg.bar.accentColor; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
    }

    SetHead { bar: pg.bar; text: Tr.t("Idő") }
    SetChoice { bar: pg.bar; key: "hour12"; icon: "󰥔"; title: Tr.t("Óra"); sub: Tr.t("A sávon, az Islandben és a képernyőzáron is"); options: [{ v: false, t: Tr.t("24 órás") }, { v: true, t: Tr.t("12 órás") }] }

    SetHead { bar: pg.bar; text: Tr.t("Dátum") }
    Wide {
        icon: "󰃭"; title: Tr.t("Sorrend"); sub: Tr.t("Nyelv szerint: magyarul az év, angolul a hónap van elöl")
        options: [{ v: "auto", t: Tr.t("Nyelv szerint") }, { v: "ymd", t: Tr.t("Év, hónap, nap") }, { v: "dmy", t: Tr.t("Nap, hónap, év") }, { v: "mdy", t: Tr.t("Hónap, nap, év") }]
        isLit: v => Prefs.o.dateOrder === v
        onPicked: v => Prefs.o.dateOrder = v
    }
    SetChoice { bar: pg.bar; key: "dateNames"; icon: "󰸗"; title: Tr.t("Hónap"); sub: Tr.t("Kiírva vagy számmal"); options: [{ v: true, t: Tr.t("Névvel") }, { v: false, t: Tr.t("Számmal") }] }
    SetSwitch { bar: pg.bar; key: "dateDay"; icon: "󰃶"; title: Tr.t("A hét napja"); sub: Tr.t("A dátum mellett") }
    Wide {
        icon: "󱂩"; title: Tr.t("Dátum a csukott Islandben"); sub: Tr.t("Az óra mellett, rövidített hónappal; a rövid az évet is elhagyja")
        options: [{ v: 0, t: Tr.t("Nincs") }, { v: 1, t: Tr.t("Rövid") }, { v: 2, t: Tr.t("Teljes") }]
        isLit: v => (!Prefs.o.clockDate ? 0 : Prefs.o.clockLong ? 2 : 1) === v
        onPicked: v => { if (v > 0) Prefs.o.clockLong = v === 2; Prefs.o.clockDate = v > 0; }
    }
}
