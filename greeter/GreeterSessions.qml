import QtQuick
import qs.core

// The desktops to log in to, up to three beside each other
Grid {
    id: gs
    property var view
    readonly property var list: view.info.sessions
    readonly property real cell: gs.columns > 2 ? 126 : 150
    columns: Math.max(1, Math.min(3, gs.list.length))
    spacing: 10
    Repeater {
        model: gs.list
        Rectangle {
            id: chip
            required property var modelData
            required property int index
            readonly property bool on: gs.view.info.chosen === index
            width: gs.cell; height: 40; radius: 20
            color: on ? gs.view.tint(gs.view.accent, 0.24) : Theme.c(over.containsMouse ? "#1EFFFFFF" : "#12FFFFFF")
            border.width: 1
            border.color: on ? gs.view.tint(gs.view.accent, 0.8) : Theme.c("#1AFFFFFF")
            Behavior on color { ColorAnimation { duration: Theme.ms(140) } }
            Row {
                anchors.centerIn: parent
                height: parent.height; spacing: 9
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: chip.modelData.id === "niri" ? "󰕰" : chip.modelData.id.startsWith("gnome") ? "\uf361" : "󰍹"; font.family: Theme.fontMono
                    font.pixelSize: Theme.fsIcon; color: chip.on ? gs.view.accent : Theme.c("#8E9AAF")
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, gs.cell - 50); elide: Text.ElideRight
                    textFormat: Text.PlainText; text: chip.modelData.name; font.family: Theme.fontText; font.pixelSize: Theme.fsText
                    font.weight: Font.DemiBold; color: chip.on ? Theme.c("#FFFFFF") : Theme.c("#A7B9CE")
                }
            }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { gs.view.info.chosen = chip.index; gs.view.focusInput(); } }
        }
    }
}
