import QtQuick
import qs.core

// In the island while the screen is being recorded: a red dot, what is going on, and for how long
Row {
    id: rl
    property var bar
    readonly property var recorder: bar.recorder
    spacing: 8
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 9; height: 9; radius: 4.5
        color: "#FF4D5E"
        // Blinks with the seconds: an animation of its own would redraw the bar all the time
        opacity: rl.recorder.secs % 2 === 0 ? 1 : 0.35
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Tr.t("Recording…"); color: Theme.textPrimary
        font.family: Theme.fontText; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: rl.recorder.time; color: rl.bar.accentColor
        font.family: Theme.fontText; font.features: Theme.tnum; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
    }
}
