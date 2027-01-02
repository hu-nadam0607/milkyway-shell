import QtQuick
import qs.core

// Endlessly scrolling text. The text is rendered once, after that only the picture moves.
Item {
    id: mq
    property string text: ""
    property color color: Theme.c("#AAB8CC")
    property bool running: false
    property real maxWidth: 250
    property real speed: 30           // pixels per second
    property real offset: 0
    readonly property real fullWidth: Math.min(maxWidth, strip.width)
    implicitWidth: fullWidth
    implicitHeight: 22
    onTextChanged: offset = 0

    // Called by the bar's shared clock
    function step(dt) { if (mq.running && mq.visible && mq.text !== "") mq.offset = (mq.offset + mq.speed * dt) % strip.width; }
    Item {
        id: strip
        width: Math.ceil(label.implicitWidth) + 34
        height: mq.height
        Text {
            textFormat: Text.PlainText
            font.family: Theme.fontText
            id: label
            text: mq.text
            color: mq.color
            font.pixelSize: Theme.fsText
            anchors.verticalCenter: parent.verticalCenter
        }
        Text { font.family: Theme.fontText; text: "✦"; color: Theme.accent; font.pixelSize: Theme.fsText; x: Math.ceil(label.implicitWidth) + 13; anchors.verticalCenter: parent.verticalCenter }
    }
    ShaderEffectSource { id: tex; sourceItem: strip; hideSource: true; smooth: true; width: 1; height: 1; opacity: 0 }
    ShaderEffect {
        anchors.fill: parent
        property var src: tex
        property real offset: Theme.lean ? 0 : mq.offset
        property real textW: strip.width
        property real boxW: width
        property real fade: 12
        fragmentShader: Qt.resolvedUrl("../shaders/marquee.frag.qsb")
    }
}
