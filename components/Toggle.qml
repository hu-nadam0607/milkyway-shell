import QtQuick
import qs.core

Rectangle {
    id: tg
    property var bar
    property bool on: false
    signal toggled()
    width: 44; height: 24; radius: 12
    color: on ? bar.alphaColor(bar.accentColor, Theme.light ? 0.85 : 0.45) : Theme.c(Theme.light ? "#48FFFFFF" : "#22FFFFFF")
    border.width: 1; border.color: on ? bar.accentColor : Theme.c("#33FFFFFF")
    Behavior on color { ColorAnimation { duration: Theme.ms(160) } }
    Rectangle { width: 18; height: 18; radius: 9; y: 3; x: tg.on ? 23 : 3; color: "#FFFFFF"; Behavior on x { NumberAnimation { duration: Theme.ms(180); easing.type: Easing.OutCubic } } }
    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: tg.toggled() }
}
