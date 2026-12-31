import QtQuick
import qs.core

// Opens a panel when the pointer touches the edge it lives behind, also while it is still closing or another panel is just going.
// Only one that was sent away under the pointer (Esc, a shortcut) waits until the pointer has left the edge.
Item {
    id: eo
    property bool atEdge: false
    property bool allowed: true
    property bool open: false
    property bool overEdge: false       // the pointer is on the part of the open panel that covers the edge
    property bool dismissed: false
    readonly property bool wanted: enabled && atEdge && allowed && !open && !dismissed
    signal openRequested()

    onWantedChanged: if (wanted) wait.restart(); else wait.stop()
    onAtEdgeChanged: dismissed = atEdge && (dismissed || !allowed)
    onAllowedChanged: if (!allowed && atEdge) dismissed = true
    onOpenChanged: { dismissed = !open && (atEdge || overEdge); if (dismissed) forget.restart(); }

    Timer { id: wait; interval: Theme.hoverMs + Prefs.o.hoverWait; onTriggered: if (eo.wanted) eo.openRequested() }
    Timer { id: forget; interval: 400; onTriggered: if (!eo.atEdge) eo.dismissed = false }
}
