import QtQuick
import qs.core

// A word from the shell that's gone in a moment and kept nowhere: lock keys, audio devices, game mode
Row {
    id: ih
    property var bar
    property bool shown: false
    readonly property var hint: bar.hint
    spacing: 10
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Theme.ms(140); easing.type: Easing.OutCubic } }

    Rectangle {
        visible: Boolean(ih.hint.swatch)
        anchors.verticalCenter: parent.verticalCenter
        width: 22; height: 22; radius: 11
        color: ih.hint.swatch || "transparent"
        border.width: 1; border.color: Theme.c("#66FFFFFF")
    }
    Text {
        visible: !ih.hint.swatch
        anchors.verticalCenter: parent.verticalCenter
        text: ih.hint.icon
        font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL
        color: ih.hint.on ? ih.bar.accentColor : Theme.textMuted
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: ih.hint.title; textFormat: Text.PlainText
        font.family: Theme.fontText; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
        color: Theme.textPrimary
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 380)
        text: ih.hint.text
        font.family: Theme.fontText; font.pixelSize: Theme.fsText; font.weight: Font.Medium
        color: ih.hint.on ? ih.bar.accentColor : Theme.textMuted
        elide: Text.ElideRight; maximumLineCount: 1; textFormat: Text.PlainText
    }
}
