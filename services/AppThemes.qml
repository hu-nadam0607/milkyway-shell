import QtQuick
import Quickshell
import qs.core

// Neovim and Yazi wear the shell's colours; they get the new ones as soon as the shell changes its own
Scope {
    id: at
    property color accent
    property color accent2
    readonly property string look: (Theme.wantLight ? "light " : "dark ") + accent + " " + accent2
    onLookChanged: soon.restart()
    Timer { id: soon; interval: 250; running: true; onTriggered: Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/app_themes.py")].concat(at.look.split(" "))) }
}
