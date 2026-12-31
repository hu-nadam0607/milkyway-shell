import QtQuick
import Quickshell.Services.Mpris
import qs.core

// Media tab: the track's "planetary system" on the left (orbit.frag), details and controls on the right.
// Draws only while visible; the island calls step().
Rectangle {
    id: mp
    property var bar
    property bool active: false
    readonly property var player: bar.activePlayer
    readonly property bool playing: player !== null && player.isPlaying
    readonly property real len: player && player.lengthSupported ? player.length : 0
    property real ratio: 0
    property real spin: 0
    property real speed: 0               // eases in and out of the rotation
    property bool gliding: false
    readonly property bool moving: playing || speed > 0.01 || gliding
    readonly property int pace: gliding || seek.pressed ? 1 : 2
    function where() { return len > 0 ? Math.max(0, Math.min(1, seek.pressed ? seek.want : player.position / len)) : 0; }
    function step(dt) {
        speed += ((playing ? 1 : 0) - speed) * (1 - Math.exp(-dt * 3));
        if (!Theme.lean) spin = (spin + dt * 0.16 * speed) % 6.2831853;
        // The planet moves steadily during playback and glides over after a jump (new track, seeking)
        const w = where(), d = w - ratio;
        gliding = Math.abs(d) > 0.004;
        ratio = gliding && !seek.pressed ? ratio + d * (1 - Math.exp(-dt * 7)) : w;
    }
    onActiveChanged: if (active) ratio = where()
    function fmt(s) {
        s = Math.max(0, Math.floor(s || 0));
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, z = v => (v < 10 ? "0" : "") + v;
        return (h > 0 ? h + ":" + z(m) : m) + ":" + z(s % 60);
    }

    height: 240
    radius: 12
    color: Theme.c("#12FFFFFF")
    border.width: 1
    border.color: Theme.c("#1AFFFFFF")

    // While paused, just check whether someone seeked from elsewhere
    Timer { interval: 500; repeat: true; triggeredOnStart: true; running: mp.active && mp.player !== null && !mp.moving; onTriggered: if (Math.abs(mp.where() - mp.ratio) > 0.0005) mp.gliding = true }

    Image {
        id: art
        width: 1; height: 1; opacity: 0       // texture source only; takes no memory while the panel is closed
        source: mp.active && mp.player ? mp.player.trackArtUrl : ""
        sourceSize: Qt.size(240, 240)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    ShaderEffect {
        id: orbit
        x: 12; y: 10
        width: 220; height: 220
        property var art: art
        property real progress: mp.ratio
        property real spin: mp.spin
        property real hasArt: art.status === Image.Ready ? 1 : 0
        readonly property var lv: mp.active && mp.playing ? mp.bar.vizLevels : []
        property vector4d lo: Qt.vector4d(lv[0] || 0, lv[1] || 0, lv[2] || 0, lv[3] || 0)
        property vector4d hi: Qt.vector4d(lv[4] || 0, lv[5] || 0, lv[6] || 0, lv[7] || 0)
        property color c1: mp.bar.accentColor
        property color c2: mp.bar.accent2Color
        property size area: Qt.size(width, height)
        property color ink: Theme.ink
        property color core: Theme.light ? "#DCE6F4" : Qt.rgba(0.03, 0.04, 0.08, 1)
        fragmentShader: Qt.resolvedUrl("../shaders/orbit.frag.qsb")
    }

    Column {
        anchors.left: orbit.right
        anchors.leftMargin: 24
        anchors.right: parent.right
        anchors.rightMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        Row {
            spacing: 8
            Text { font.family: Theme.fontText; text: "✦"; color: mp.bar.accentColor; font.pixelSize: Theme.fsText }
            Text {
                font.family: Theme.fontText
                text: mp.player ? (mp.playing ? Tr.t("Now playing") : Tr.t("Paused")) + (mp.player.identity ? "  •  " + mp.player.identity : "") : Tr.t("Silence in the galaxy")
                color: mp.bar.accentColor; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
            }
        }

        Column {
            width: parent.width
            spacing: 4
            Text {
                font.family: Theme.fontText; textFormat: Text.PlainText; width: parent.width
                text: mp.player ? (mp.player.trackTitle || Tr.t("Unknown track")).replace(/\s*\n\s*/g, " ") : Tr.t("Start a track in any player")
                color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.Bold; wrapMode: Text.Wrap; maximumLineCount: 2
                elide: Text.ElideRight
            }
            Text {
                font.family: Theme.fontText; textFormat: Text.PlainText; width: parent.width; visible: text !== ""
                text: mp.player ? (mp.player.trackArtist || "") : ""; color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText; elide: Text.ElideRight
            }
            Text {
                font.family: Theme.fontText; textFormat: Text.PlainText; width: parent.width; visible: text !== ""
                text: mp.player ? (mp.player.trackAlbum || "") : ""; color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText; elide: Text.ElideRight
            }
        }

        // Comet: the tail is what has been played, the head can be dragged
        Column {
            width: parent.width
            spacing: 4
            visible: mp.len > 0
            Item {
                id: track
                width: parent.width; height: 14
                Rectangle { width: parent.width; height: 2; radius: 1; color: Theme.c("#22FFFFFF"); anchors.verticalCenter: parent.verticalCenter }
                Repeater {
                    model: [0.07, 0.19, 0.31, 0.46, 0.58, 0.73, 0.84, 0.95]
                    Rectangle {
                        required property real modelData; required property int index; x: track.width * modelData
                        y: 7 + (index % 3 - 1) * 4 - height / 2; width: 2; height: 2; radius: 1
                        color: modelData <= mp.ratio ? mp.bar.accent2Color : Theme.c("#50FFFFFF")
                    }
                }
                Rectangle {
                    width: track.width * mp.ratio; height: 4; radius: 2
                    anchors.verticalCenter: parent.verticalCenter
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: mp.bar.alphaColor(mp.bar.accentColor, 0.12) }
                        GradientStop { position: 1; color: mp.bar.accent2Color }
                    }
                }
                Rectangle {
                    x: track.width * mp.ratio - 7; width: 14; height: 14; radius: 7
                    color: mp.bar.alphaColor(mp.bar.accent2Color, 0.35)
                    Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: Theme.c("#FFFFFF") }
                }
                MouseArea {
                    id: seek
                    property real want: 0
                    function at(x) { want = Math.max(0, Math.min(1, x / width)); }
                    anchors.fill: parent
                    enabled: mp.player !== null && mp.player.canSeek
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onPressed: mouse => { at(mouse.x); mp.gliding = true; }
                    onPositionChanged: mouse => at(mouse.x)
                    onReleased: if (mp.player) mp.player.position = want * mp.len
                }
            }
            Item {
                width: parent.width; height: 18
                Text { font.family: Theme.fontText; text: mp.fmt(mp.ratio * mp.len); color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }
                Text { font.family: Theme.fontText; anchors.right: parent.right; text: mp.fmt(mp.len); color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 14
            Repeater {
                model: ["shuffle", "prev", "play", "next", "loop"]
                Rectangle {
                    id: btn
                    required property string modelData
                    readonly property var pl: mp.player
                    readonly property bool main: modelData === "play"
                    readonly property bool side: modelData === "shuffle" || modelData === "loop"
                    readonly property bool lit: pl !== null && (modelData === "shuffle" ? pl.shuffleSupported && pl.shuffle : modelData === "loop" ? pl.loopSupported && pl.loopState !== MprisLoopState.None : false)
                    readonly property bool can: pl !== null && (main ? pl.canTogglePlaying
                        : modelData === "prev" ? pl.canGoPrevious : modelData === "next" ? pl.canGoNext
                        : modelData === "shuffle" ? pl.shuffleSupported && pl.canControl : pl.loopSupported && pl.canControl)
                    width: main ? 46 : 34; height: width; radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: can ? 1 : 0.35
                    color: main ? mp.bar.alphaColor(mp.bar.accentColor, ma.containsMouse ? 0.5 : 0.32) : (ma.containsMouse ? Theme.c("#30FFFFFF") : (side ? "transparent" : Theme.c("#16FFFFFF")))
                    border.width: side ? 0 : 1
                    border.color: main ? mp.bar.accentColor : Theme.c("#22FFFFFF")
                    scale: ma.pressed ? 0.92 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.ms(110); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Theme.ms(130) } }
                    Text {
                        anchors.centerIn: parent
                        text: btn.modelData === "shuffle" ? "󰒝" : btn.modelData === "prev" ? "󰒮" : btn.modelData === "next" ? "󰒭"
                            : btn.modelData === "loop" ? (btn.lit && btn.pl.loopState === MprisLoopState.Track ? "󰑘" : "󰑖") : (mp.playing ? "󰏤" : "󰐊")
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fsIconL
                        color: btn.lit ? mp.bar.accent2Color : Theme.c("#FFFFFF")
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: btn.can
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const p = btn.pl;
                            if (btn.modelData === "prev") p.previous();
                            else if (btn.modelData === "next") p.next();
                            else if (btn.modelData === "shuffle") p.shuffle = !p.shuffle;
                            else if (btn.modelData === "loop") p.loopState = p.loopState === MprisLoopState.None ? MprisLoopState.Playlist : (p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None);
                            else p.togglePlaying();
                        }
                    }
                }
            }
        }
    }
}
