import QtQuick
import qs.core

Row {
    id: iv
    property var bar
    property bool shown: false
    readonly property var audio: bar.sink ? bar.sink.audio : null
    readonly property bool muted: audio !== null && audio.muted
    spacing: 10
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Theme.ms(140); easing.type: Easing.OutCubic } }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: iv.muted ? "󰖁" : "󰕾"
        font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon
        color: iv.muted ? Theme.textMuted : iv.bar.accentColor
    }
    Rectangle {
        width: 120; height: 6; radius: 3; color: Theme.c("#26FFFFFF")
        anchors.verticalCenter: parent.verticalCenter
        Rectangle {
            width: parent.width * (iv.audio ? Math.max(0, Math.min(1, iv.audio.volume)) : 0)
            height: parent.height; radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: iv.muted ? Theme.textMuted : iv.bar.accentColor }
                GradientStop { position: 1; color: iv.muted ? Theme.textMuted : iv.bar.accent2Color }
            }
            Behavior on width { NumberAnimation { duration: Theme.ms(160); easing.type: Easing.OutCubic } }
        }
    }
    Text {
        font.family: Theme.fontText
        font.features: Theme.tnum
        width: 38; horizontalAlignment: Text.AlignRight
        anchors.verticalCenter: parent.verticalCenter
        text: iv.muted ? "MUTE" : Math.round((iv.audio ? iv.audio.volume : 0) * 100) + "%"
        color: Theme.textPrimary; font.pixelSize: Theme.fsText; font.bold: true
    }
}
