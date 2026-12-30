import QtQuick
import Quickshell
import Quickshell.Io

// Game mode: Niri draws every window without transparency, blur and rounded corners until it's switched off.
// It works through modules/game.kdl, which the Niri config includes last; Niri notices the change by itself.
// Meant for the moment only: a mark in the runtime directory, gone after logging out, tells whether it still counts.
Scope {
    id: gm
    property bool active: false
    signal switched(bool on)

    function toggle() { gm.set(!gm.active); }
    function set(on) {
        if (on === gm.active) return;
        gm.write(on);
        gm.switched(on);
    }
    function write(on) {
        gm.active = on;
        mark.setText(on ? "1" : "0");
        rules.setText(gm.head + (on ? gm.body : ""));
    }

    readonly property string head: "// Written by milkyway-shell: the rules of game mode while it is on, nothing otherwise\n"
    readonly property string body: `window-rule {
    geometry-corner-radius 0
    clip-to-geometry false
    opacity 1.0

    background-effect {
        blur false
    }

    popups {
        opacity 1.0
        geometry-corner-radius 0

        background-effect {
            blur false
        }
    }
}
`
    FileView { id: mark; path: Quickshell.env("XDG_RUNTIME_DIR") + "/milkyway-game"; blockLoading: true; printErrors: false }
    FileView { id: rules; path: Quickshell.env("HOME") + "/.config/niri/modules/game.kdl"; blockLoading: true; printErrors: false }
    Component.onCompleted: {
        const now = rules.text() || "";
        if (now.includes("window-rule") && mark.text().trim() === "1") gm.active = true;
        else if (now !== gm.head) gm.write(false);
    }
}
