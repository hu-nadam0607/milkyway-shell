pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The user's own files. The shell's folder holds nothing personal, so it can be updated or replaced freely.
Singleton {
    readonly property string config: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/milkyway-shell/"
    readonly property string prefs: config + "prefs.json"
    readonly property string style: config + "style.json"
    readonly property string lastWallpaper: config + "last_wallpaper"

    // The shell's part of the Niri configuration: a folder of its own if it was installed next to the user's (scripts/paths.py)
    readonly property string niri: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/niri/"
    readonly property bool beside: mark.loaded
    readonly property string modules: niri + (beside ? "milkyway/modules/" : "modules/")
    FileView { id: mark; path: niri + "milkyway/top.kdl"; blockLoading: true; printErrors: false }
}
