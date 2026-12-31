import QtQuick
import qs.core

// The power modes side by side in one trough, with the chosen one filled; the filling glides over
Rectangle {
    id: pm
    property var bar
    property bool named: false                  // with their names, where there is room
    readonly property int at: Math.max(0, Power.modes.indexOf(Power.mode))
    readonly property real part: (width - 6) / Math.max(1, Power.modes.length)
    height: 44; radius: 14
    color: Theme.c("#14FFFFFF")
    border.width: 1; border.color: Theme.c("#1EFFFFFF")

    Rectangle {
        x: 3 + pm.at * pm.part; y: 3
        width: pm.part; height: parent.height - 6; radius: 11
        color: pm.bar.alphaColor(pm.bar.accentColor, 0.30)
        border.width: 1; border.color: pm.bar.alphaColor(pm.bar.accentColor, 0.8)
        Behavior on x { NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }
    }
    Repeater {
        model: Power.modes
        Item {
            id: one
            required property string modelData
            required property int index
            readonly property bool sel: pm.at === index
            x: 3 + index * pm.part; y: 3
            width: pm.part; height: pm.height - 6
            Row {
                anchors.centerIn: parent
                spacing: 8
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Power.icon(one.modelData); font.family: Theme.fontMono; font.pixelSize: pm.named ? Theme.fsIcon : 24
                    color: one.sel || ma.containsMouse ? Theme.c("#FFFFFF") : Theme.c("#9FB2C6")
                }
                Text {
                    visible: pm.named
                    width: Math.min(implicitWidth, one.width - 40); elide: Text.ElideRight
                    anchors.verticalCenter: parent.verticalCenter
                    text: Power.name(one.modelData); font.family: Theme.fontText; font.pixelSize: Theme.fsText; font.weight: one.sel ? Font.DemiBold : Font.Normal
                    color: one.sel || ma.containsMouse ? Theme.c("#FFFFFF") : Theme.c("#C6D3E2")
                }
            }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Power.set(one.modelData) }
        }
    }
}
