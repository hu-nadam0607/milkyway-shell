pragma Singleton
import QtQuick
import Quickshell

// The user's own files. The shell's folder holds nothing personal, so it can be updated or replaced freely.
Singleton {
    readonly property string config: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/milkyway-shell/"
    readonly property string prefs: config + "prefs.json"
    readonly property string style: config + "style.json"
    readonly property string lastWallpaper: config + "last_wallpaper"
}
