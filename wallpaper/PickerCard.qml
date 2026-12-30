import QtQuick
import qs.core

// A slanted slice of a wallpaper that opens up to 21:9 as it reaches the middle
Item {
    id: card
    property var picker
    property var lane
    property bool live: true
    required property var modelData
    required property int index
    readonly property real d: {
        const n = picker.count, raw = card.index - picker.pos;
        return raw - Math.round(raw / n) * n;
    }
    readonly property real focusAmt: Math.max(0, 1 - Math.abs(d))
    readonly property real bodyW: lane.slim + (lane.wide - lane.slim) * focusAmt
    readonly property bool near: Math.abs(d) <= lane.reach
    width: bodyW + lane.skew
    height: lane.height - 4
    y: 2
    x: lane.width / 2 - width / 2 + d * (lane.slim + lane.gap) + Math.max(-1, Math.min(1, d)) * (lane.wide - lane.slim) / 2
    visible: near
    opacity: Math.max(0, Math.min(1, lane.reach + 0.2 - Math.abs(d))) * (1 - 0.35 * Math.abs(d) / lane.reach)

    Loader {
        anchors.fill: parent
        active: card.near && card.live
        sourceComponent: Item {
            Image {
                id: thumb
                width: 1024; height: 432
                visible: false
                source: Theme.fileUrl(card.modelData.thumb)
                asynchronous: true
                cache: true
                mipmap: true
            }
            ShaderEffect {
                anchors.fill: parent
                property var tex: thumb
                property real skew: lane.skew
                property real radius: 13
                property real lift: card.focusAmt
                property real loaded: thumb.status === Image.Ready ? 1 : 0
                Behavior on loaded { NumberAnimation { duration: Theme.ms(180) } }
                property real shift: Math.max(-1, Math.min(1, card.d / 5))
                property real imgAspect: 1024 / 432
                property real hover: cardMa.containsMouse ? 1 : 0
                Behavior on hover { NumberAnimation { duration: Theme.ms(140) } }
                property size size: Qt.size(width, height)
                property color accent: card.modelData.c1 ? picker.rgb(card.modelData.c1) : Theme.accent
                property color accent2: card.modelData.c2 ? picker.rgb(card.modelData.c2) : Theme.accent
                fragmentShader: Qt.resolvedUrl("../shaders/card.frag.qsb")
            }
            Rectangle {
                visible: card.modelData.video
                width: 26; height: 26; radius: 13
                x: lane.skew + 10; y: 12
                color: "#A00A0D16"
                Text { anchors.centerIn: parent; text: "󰐊"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: "#FFFFFF" }
            }
            Rectangle {
                visible: card.modelData.path === picker.active
                width: 8; height: 8; radius: 4
                x: 20; y: parent.height - 20
                color: Theme.c("#7BE0A0")
            }
        }
    }
    MouseArea {
        id: cardMa
        x: lane.skew / 2; width: card.bodyW; height: parent.height
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { if (Math.abs(card.d) < 0.5) picker.applySelected(); else picker.index += Math.round(card.d); }
    }
}
