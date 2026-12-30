pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Pictures of the programs: the ones app_themes.py found (Papirus first), or whatever the system has under the name
Singleton {
    id: root
    property var found: ({})
    function of(name) {
        if (!name) return "";
        if (name.startsWith("/")) return Theme.fileUrl(name);
        return Prefs.o.ownIcons && found[name] ? Theme.fileUrl(found[name]) : Quickshell.iconPath(name, true);
    }
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/milkyway-shell/icons.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.found = JSON.parse(text()); } catch (e) {} }
    }
}
