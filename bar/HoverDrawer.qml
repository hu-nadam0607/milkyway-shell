import QtQuick
import qs.core

// Opens a drawer when the pointer rests on its button, closes it once the pointer has left both.
// A drawer opened from the keyboard is never closed by the mouse.
Item {
    id: hd
    property bool buttonHovered: false
    property bool drawerHovered: false
    property bool open: false
    property int delay: 110
    property bool byHover: false
    readonly property bool hovered: buttonHovered || (open && drawerHovered)
    signal openRequested()
    signal closeRequested()

    onHoveredChanged: {
        if (hovered) {
            closeTimer.stop();
            if (enabled && !open) openTimer.restart();
        } else {
            openTimer.stop();
            if (open && byHover) closeTimer.restart();
        }
    }
    onOpenChanged: { openTimer.stop(); if (!open) byHover = false; }

    Timer { id: openTimer; interval: hd.delay + Prefs.o.hoverWait; onTriggered: if (hd.buttonHovered && !hd.open) { hd.byHover = true; hd.openRequested(); } }
    Timer { id: closeTimer; interval: 280; onTriggered: if (hd.open && hd.byHover && !hd.hovered) hd.closeRequested() }
}
