pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Language of the shell. The texts in the code are Hungarian and double as keys into lang/en.json,
// which the Python scripts use too (scripts/lang.py). A text that is missing there simply stays as it is.
Singleton {
    id: root
    readonly property bool en: Prefs.o.lang === "en"
    readonly property var locale: Qt.locale(en ? "en_GB" : "hu_HU")
    readonly property string comma: en ? "." : ","
    readonly property var words: {
        if (!en) return null;
        try { return JSON.parse(file.text()); } catch (e) { return null; }
    }
    function t(s) { return words !== null && words[s] !== undefined ? words[s] : s; }
    function f(s, a) { return t(s).replace("%1", a); }

    FileView { id: file; path: root.en ? Quickshell.shellPath("lang/en.json") : ""; blockLoading: true; printErrors: false }
}
