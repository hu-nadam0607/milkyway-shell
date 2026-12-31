import QtQuick
import qs.core

// A file on its way over Bluetooth: the bar fills as it goes, the cross calls it off
Row {
    id: tf
    property var bar
    property bool shown: false
    readonly property var now: bar.bt.transfer
    property var last: ({ way: "out", ratio: 0 })         // stays put while the island folds up
    onNowChanged: if (now !== null) last = now
    spacing: 10
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Theme.ms(140); easing.type: Easing.OutCubic } }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: tf.last.way === "in" ? "󰇚" : "󰕒"
        font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon
        color: tf.bar.accentColor
    }
    Rectangle {
        width: 120; height: 6; radius: 3; color: Theme.c("#26FFFFFF")
        anchors.verticalCenter: parent.verticalCenter
        Rectangle {
            width: parent.width * tf.last.ratio
            height: parent.height; radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: tf.bar.accentColor }
                GradientStop { position: 1; color: tf.bar.accent2Color }
            }
            Behavior on width { enabled: tf.shown; NumberAnimation { duration: Theme.ms(400); easing.type: Easing.OutCubic } }
        }
    }
    Text {
        font.family: Theme.fontText
        font.features: Theme.tnum
        width: 38; horizontalAlignment: Text.AlignRight
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(tf.last.ratio * 100) + "%"
        color: Theme.textPrimary; font.pixelSize: Theme.fsText; font.bold: true
    }
    Rectangle {
        width: 22; height: 22; radius: 11
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.c(over.containsMouse ? "#33FFFFFF" : "#14FFFFFF")
        Text { anchors.centerIn: parent; text: "✕"; font.family: Theme.fontText; font.pixelSize: Theme.fsText; color: over.containsMouse ? Theme.textPrimary : Theme.textMuted }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tf.bar.bt.cancel() }
    }
}
