import QtQuick
import qs.core

// What is playing, with controls that work while locked
LockCard {
    id: lm
    property var view
    height: 140
    Row {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 16
        // The media tab's planetary system: round cover, playback as its orbit
        Item {
            width: 124; height: 124
            Image {
                id: art
                width: 1; height: 1; opacity: 0       // texture source only
                source: lm.view.player ? lm.view.player.trackArtUrl : ""
                sourceSize: Qt.size(160, 160)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            ShaderEffect {
                anchors.fill: parent
                property var art: art
                readonly property var pl: lm.view.player
                property real progress: pl && pl.lengthSupported && pl.length > 0 ? (lm.view.now, Math.max(0, Math.min(1, pl.position / pl.length))) : 0
                property real spin: pl && pl.isPlaying ? lm.view.t * 0.16 : 0
                property real hasArt: art.status === Image.Ready ? 1 : 0
                property vector4d lo: Qt.vector4d(0, 0, 0, 0)
                property vector4d hi: Qt.vector4d(0, 0, 0, 0)
                property color c1: lm.view.accent
                property color c2: lm.view.accent2
                property size area: Qt.size(width, height)
                property color ink: Theme.ink
                property color core: Theme.light ? "#DCE6F4" : Qt.rgba(0.03, 0.04, 0.08, 1)
                fragmentShader: Qt.resolvedUrl("../shaders/orbit.frag.qsb")
            }
        }
        Column {
            width: parent.width - 140
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Text {
                font.family: Theme.fontText
                width: parent.width; elide: Text.ElideRight
                text: lm.view.player ? (lm.view.player.trackTitle || Tr.t("Unknown track")) : Tr.t("No music playing")
                textFormat: Text.PlainText
                color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
            }
            Text {
                font.family: Theme.fontText
                width: parent.width; elide: Text.ElideRight
                visible: text !== ""
                text: lm.view.player ? (lm.view.player.trackArtist || "") : ""
                textFormat: Text.PlainText
                color: Theme.c("#A7B9CE"); font.pixelSize: Theme.fsText
            }
            Row {
                visible: lm.view.player !== null
                topPadding: 4
                spacing: 8
                Repeater {
                    model: ["prev", "play", "next"]
                    delegate: Rectangle {
                        required property string modelData
                        width: 34; height: 34; radius: 17
                        color: mma.containsMouse ? Theme.c("#33FFFFFF") : (modelData === "play" ? lm.view.tint(lm.view.accent, 0.35) : Theme.c("#16FFFFFF"))
                        Text {
                            anchors.centerIn: parent
                            text: modelData === "prev" ? "󰒮" : (modelData === "next" ? "󰒭" : (lm.view.player && lm.view.player.isPlaying ? "󰏤" : "󰐊"))
                            font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL; color: Theme.c("#FFFFFF")
                        }
                        MouseArea {
                            id: mma
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (lm.view.player) {
                                    if (modelData === "prev") lm.view.player.previous();
                                    else if (modelData === "next") lm.view.player.next();
                                    else lm.view.player.togglePlaying();
                                }
                                lm.view.focusInput();
                            }
                        }
                    }
                }
            }
        }
    }
}
