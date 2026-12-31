import QtQuick
import qs.core

// The frame's shadow, or the piece of it that falls inside this item. Comes from one small ready-made
// picture that only gets stretched, so it costs next to nothing. The curve is the one in shaders/morph.frag.
Item {
    id: fs
    property var bar
    property real sx: 0                 // where this piece sits on the screen
    property real sy: 0
    clip: true
    visible: Prefs.o.shadow > 0 && Theme.frameK > 0
    opacity: Theme.frameK * Theme.shadowK * Prefs.o.shadow / 100
    BorderImage {
        x: fs.bar.frameW - fs.sx
        y: fs.bar.barH - fs.sy
        width: fs.bar.scrW - 2 * fs.bar.frameW
        height: fs.bar.scrH - fs.bar.barH - fs.bar.frameW
        source: "../assets/frameshadow.png"
        border { left: 40; right: 40; top: 40; bottom: 40 }
    }
}
