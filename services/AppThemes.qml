import QtQuick
import Quickshell
import qs.core

// Other programs wear the shell's colours, icons and cursor; they get the new ones as soon as the shell changes its own
Scope {
    id: at
    property color accent
    property color accent2
    readonly property string look: (Theme.wantLight ? "light " : "dark ") + accent + " " + accent2 + (Prefs.o.ownIcons ? " icons" : "") + (Prefs.o.ownCursor ? " cursor" : "")
    onLookChanged: soon.restart()
    Timer { id: soon; interval: 250; running: true; onTriggered: Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/app_themes.py")].concat(at.look.split(" "))) }
    // A program came or went: it needs a planet too
    Connections { target: DesktopEntries; function onApplicationsChanged() { calm.restart(); } }
    Timer { id: calm; interval: 4000; onTriggered: soon.restart() }
}
