import QtQuick
import qs.components
import qs.core

// Scrolling artist and title of whatever is playing. Short of room only the note stays.
Item {
    id: ml
    property var bar
    property bool wanted: false
    readonly property real songW: marquee.fullWidth + gap          // the whole text and its distance from the note
    readonly property real noteW: Theme.fsIcon + 2 * cap.inset
    readonly property real gap: 6
    function step(dt) { marquee.step(dt); }
    width: cap.width
    height: cap.height

    // First the others make room, then it fades in; the other way round when it goes
    property real here: wanted ? 1 : 0
    Behavior on here { NumberAnimation { duration: Theme.ms(300); easing.type: Easing.InOutQuad } }
    property real grow: bar.fit.song
    Behavior on grow { NumberAnimation { duration: Theme.ms(360); easing.type: Easing.InOutQuad } }
    opacity: Math.max(0, 2 * here - 1)
    visible: here > 0

    Capsule {
        id: cap
        bar: ml.bar
        shown: Prefs.o.capMedia
        pad: 10
        hot: zone.containsMouse || ml.bar.activePopup === "media"
        Item {
            width: Theme.fsIcon + ml.bar.fit.songNow
            height: parent.height
            opacity: ml.bar.playing ? 1 : 0.55
            Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }
            Glyph {
                text: ml.bar.playing || !ml.wanted ? "󰎆" : "󰏤"
                width: Theme.fsIcon; horizontalAlignment: Text.AlignHCenter      // the note and the pause sign differ in width
                font.pixelSize: Theme.fsIcon; color: ml.bar.accent2Color
            }
            Marquee {
                id: marquee
                readonly property string now: ml.bar.activePlayer ? [ml.bar.activePlayer.trackArtist, ml.bar.activePlayer.trackTitle].filter(x => x).join("  –  ").replace(/\s*\n\s*/g, " ") : ""
                onNowChanged: if (ml.wanted) text = now        // a player that quits leaves its last words until the capsule is gone
                Connections { target: ml; function onWantedChanged() { if (ml.wanted) marquee.text = marquee.now; } }
                Component.onCompleted: text = now
                x: Theme.fsIcon + ml.gap
                width: Math.max(0, ml.bar.fit.songNow - ml.gap)
                visible: width > 0
                anchors.verticalCenter: parent.verticalCenter
                running: ml.bar.playing
            }
        }
    }
    HoverZone { id: zone; enabled: ml.wanted; bar: ml.bar; kind: "media" }
}
