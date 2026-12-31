import QtQuick
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    SetHead { bar: pg.bar; text: Tr.t("Panels") }
    SetSlider { bar: pg.bar; key: "tempo"; min: 50; max: 200; step: 5; icon: "󰓅"; title: Tr.t("Pace"); sub: Tr.t("Speed of opening, closing and morphing") }
    SetSlider { bar: pg.bar; key: "bounce"; min: 0; max: 200; step: 5; icon: "󰥛"; title: Tr.t("Bounce"); sub: Tr.t("0% = smooth arrival, no overshoot") }
    Rectangle {
        // Try it out: click, and the planet glides across at the new tempo
        id: demo
        property bool far: false
        width: parent.width; height: 58; radius: 14; color: Theme.c("#10FFFFFF"); border.width: 1; border.color: Theme.c("#16FFFFFF")
        Rectangle { x: 34; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 68; height: 2; color: Theme.c("#1CFFFFFF") }
        Text { font.family: Theme.fontText; anchors.centerIn: parent; anchors.verticalCenterOffset: 16; text: Tr.t("Click to try it"); color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText }
        Morph { id: dm; to: demo.far ? 1 : 0; response: 0.46; damping: 0.80 }
        Rectangle {
            x: 40 + dm.value * (demo.width - 80 - width); anchors.verticalCenter: parent.verticalCenter
            width: 26; height: 26; radius: 13; border.width: 1; border.color: pg.bar.accent2Color
            gradient: Gradient { GradientStop { position: 0; color: pg.bar.accentColor } GradientStop { position: 1; color: Qt.darker(pg.bar.accentColor, 2.2) } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: demo.far = !demo.far }
    }

    SetHead { bar: pg.bar; text: Tr.t("Continuous motion") }
    SetChoice {
        bar: pg.bar; key: "spinPace"; icon: "󰑓"; title: Tr.t("Island rotations"); sub: Tr.t("Economy: half the frames, less CPU")
        options: [{ v: 1, t: Tr.t("Smooth") }, { v: 2, t: Tr.t("Economy") }]
    }
    SetSwitch { bar: pg.bar; key: "wsPulse"; icon: "󰐰"; title: Tr.t("Flash when switching workspaces"); sub: Tr.t("Bottom edge of the bar and the Island's rim") }

    SetHead { bar: pg.bar; text: Tr.t("Wallpaper") }
    SetSwitch { bar: pg.bar; key: "wpLive"; icon: "󰕧"; title: Tr.t("Live wallpaper moves"); sub: Tr.t("When off, a still of the video is shown; also among the quick switches") }
    SetSlider {
        bar: pg.bar; key: "wpMs"; min: 500; max: 4000; step: 100; fmt: v => (v / 1000).toFixed(1).replace(".", Tr.comma) + Tr.t(" s"); icon: "󰸉"
        title: Tr.t("Length of the transition"); sub: Tr.t("The wave and the border colours together")
    }
}
