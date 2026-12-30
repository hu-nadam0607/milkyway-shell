import QtQuick
import Quickshell
import Quickshell.Services.Polkit

// Asks for the password when a program wants administrator rights (polkit). Works for this session only,
// and steps back if another agent is already running. The panel exists only while there is a question.
Scope {
    id: aa
    required property var bar
    property bool caps: false            // Caps Lock is on
    readonly property bool active: agent.isActive
    signal opening()

    PolkitAgent { id: agent }
    onActiveChanged: if (active) { aa.opening(); loader.activeAsync = true; }

    LazyLoader {
        id: loader
        AuthPanel {
            bar: aa.bar
            flow: agent.flow
            open: aa.active
            caps: aa.caps
            onGone: Qt.callLater(() => { if (!aa.active) loader.active = false; })
        }
    }
}
