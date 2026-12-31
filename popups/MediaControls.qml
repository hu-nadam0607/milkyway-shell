import QtQuick
import qs.core

// Compact player below the title in the bar: the cover melts into the glass, next to it title, artist and three buttons.
// The full player, with progress and seeking, is the Island's media tab.
Item {
    id: mc
    property var bar
    property bool open: false            // the cover is only kept in memory while this is on screen
    readonly property var player: bar.activePlayer
    readonly property bool playing: player !== null && player.isPlaying
    readonly property real wantedHeight: Math.max(104, info.implicitHeight + 24)
    function line(s) { return (s || "").replace(/\s*\n\s*/g, " "); }

    Image {
        id: art
        property bool shown: false
        width: 1; height: 1; opacity: 0  // texture source only
        source: mc.open && mc.player ? mc.player.trackArtUrl : ""
        sourceSize: Qt.size(256, 256)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
        onStatusChanged: if (status !== Image.Loading) shown = status === Image.Ready
    }
    ShaderEffect {
        id: cover
        x: 1
        width: mc.wantedHeight + 14; height: mc.height
        property var art: art
        property real hasArt: art.shown ? 1 : 0
        property real melt: 26
        property size area: Qt.size(width, height)
        property color c1: mc.bar.accentColor
        property color c2: mc.bar.accent2Color
        fragmentShader: Qt.resolvedUrl("../shaders/cover.frag.qsb")
        Behavior on hasArt { NumberAnimation { duration: Theme.ms(260); easing.type: Easing.OutCubic } }
    }

    Column {
        id: info
        anchors.left: cover.right
        anchors.leftMargin: 4
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: (mc.wantedHeight - implicitHeight) / 2
        spacing: 2

        Text {
            font.family: Theme.fontText; textFormat: Text.PlainText; width: parent.width
            text: mc.player ? (mc.line(mc.player.trackTitle) || Tr.t("Unknown track")) : Tr.t("No music playing"); color: Theme.c("#FFFFFF")
            font.pixelSize: Theme.fsText; font.weight: Font.DemiBold; elide: Text.ElideRight
        }
        Text {
            font.family: Theme.fontText; textFormat: Text.PlainText; width: parent.width; visible: text !== ""
            text: mc.player ? mc.line(mc.player.trackArtist) : ""; color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText; elide: Text.ElideRight
        }
        Item { width: 1; height: 6 }

        Row {
            x: -7                        // the first icon lines up with the text
            spacing: 4
            Repeater {
                model: ["prev", "play", "next"]
                Rectangle {
                    id: btn
                    required property string modelData
                    readonly property bool main: modelData === "play"
                    readonly property bool can: mc.player !== null && (main ? mc.player.canTogglePlaying : (modelData === "prev" ? mc.player.canGoPrevious : mc.player.canGoNext))
                    width: main ? 48 : 32; height: 30; radius: 15
                    opacity: can ? 1 : 0.35
                    color: main ? mc.bar.alphaColor(mc.bar.accentColor, ma.containsMouse ? 0.46 : 0.28) : (ma.containsMouse ? Theme.c("#22FFFFFF") : Theme.c("#00FFFFFF"))
                    scale: ma.pressed ? 0.92 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.ms(110); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Theme.ms(130) } }
                    Text {
                        anchors.centerIn: parent
                        text: btn.modelData === "prev" ? "󰒮" : (btn.modelData === "next" ? "󰒭" : (mc.playing ? "󰏤" : "󰐊"))
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fsIconL
                        color: Theme.c("#FFFFFF")
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: btn.can
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (btn.modelData === "prev") mc.player.previous();
                            else if (btn.modelData === "next") mc.player.next();
                            else mc.player.togglePlaying();
                        }
                    }
                }
            }
        }
    }
}
