import QtQuick
import qs.components
import qs.core

// Scrolling artist and title of whatever is playing
Item {
    id: ml
    property var bar
    function step(dt) { marquee.step(dt); }
    width: cap.width
    height: cap.height

    Capsule {
        id: cap
        bar: ml.bar
        shown: Prefs.o.capMedia
        pad: 10
        hot: zone.containsMouse || ml.bar.activePopup === "media"
        Row {
            height: parent.height
            spacing: 6
            opacity: ml.bar.playing ? 1 : 0.55
            Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }
            Glyph {
                text: ml.bar.playing ? "󰎆" : "󰏤"
                width: Theme.fsIcon; horizontalAlignment: Text.AlignHCenter      // the note and the pause sign differ in width
                font.pixelSize: Theme.fsIcon; color: ml.bar.accent2Color
            }
            Marquee {
                id: marquee
                anchors.verticalCenter: parent.verticalCenter
                running: ml.bar.playing
                text: ml.bar.activePlayer ? [ml.bar.activePlayer.trackArtist, ml.bar.activePlayer.trackTitle].filter(x => x).join("  –  ").replace(/\s*\n\s*/g, " ") : ""
            }
        }
    }
    HoverZone { id: zone; bar: ml.bar; kind: "media" }
}
