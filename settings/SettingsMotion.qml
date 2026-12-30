import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    SetHead { bar: pg.bar; text: Tr.t("Panelek") }
    SetSlider { bar: pg.bar; key: "tempo"; min: 50; max: 200; step: 5; icon: "󰓅"; title: Tr.t("Tempó"); sub: Tr.t("Nyílás, csukódás, átalakulás sebessége") }
    SetSlider { bar: pg.bar; key: "bounce"; min: 0; max: 200; step: 5; icon: "󰥛"; title: Tr.t("Rugalmasság"); sub: Tr.t("0% = sima beérkezés, túllendülés nélkül") }
    Rectangle {
        // Try it out: click, and the planet glides across at the new tempo
        id: demo
        property bool far: false
        width: parent.width; height: 58; radius: 14; color: Theme.c("#10FFFFFF"); border.width: 1; border.color: Theme.c("#16FFFFFF")
        Rectangle { x: 34; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 68; height: 2; color: Theme.c("#1CFFFFFF") }
        Text { font.family: Theme.fontText; anchors.centerIn: parent; anchors.verticalCenterOffset: 16; text: Tr.t("Kattints a kipróbáláshoz"); color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText }
        Morph { id: dm; to: demo.far ? 1 : 0; response: 0.46; damping: 0.80 }
        Rectangle {
            x: 40 + dm.value * (demo.width - 80 - width); anchors.verticalCenter: parent.verticalCenter
            width: 26; height: 26; radius: 13; border.width: 1; border.color: pg.bar.accent2Color
            gradient: Gradient { GradientStop { position: 0; color: pg.bar.accentColor } GradientStop { position: 1; color: Qt.darker(pg.bar.accentColor, 2.2) } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: demo.far = !demo.far }
    }

    SetHead { bar: pg.bar; text: Tr.t("Folyamatos mozgások") }
    SetChoice { bar: pg.bar; key: "spinPace"; icon: "󰑓"; title: Tr.t("Island forgásai"); sub: Tr.t("Takarékos: fele annyi képkocka, kevesebb CPU"); options: [{ v: 1, t: Tr.t("Sima") }, { v: 2, t: Tr.t("Takarékos") }] }
    SetSwitch { bar: pg.bar; key: "wsPulse"; icon: "󰐰"; title: Tr.t("Felvillanás munkaterület-váltáskor"); sub: Tr.t("A sáv alsó éle és az Island kerete") }

    SetHead { bar: pg.bar; text: Tr.t("Háttérkép") }
    SetSwitch { bar: pg.bar; key: "wpLive"; icon: "󰕧"; title: Tr.t("Élő háttér mozgása"); sub: Tr.t("Kikapcsolva a videó állóképe látszik; a gyorskapcsolók közt is ott van") }
    SetSlider { bar: pg.bar; key: "wpMs"; min: 500; max: 4000; step: 100; fmt: v => (v / 1000).toFixed(1).replace(".", Tr.comma) + Tr.t(" mp"); icon: "󰸉"; title: Tr.t("Váltás hossza"); sub: Tr.t("A hullám és a keretszínek együtt") }
}
