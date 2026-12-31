pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Language of the shell. The code is in English and its texts double as keys into lang/hu.json, which the
// Python scripts use too (scripts/lang.py). A text that is missing there simply stays English.
Singleton {
    id: root
    readonly property bool en: Prefs.o.lang !== "hu"
    readonly property var locale: Qt.locale(en ? "en_GB" : "hu_HU")
    readonly property string comma: en ? "." : ","
    readonly property var words: {
        if (en) return null;
        try { return JSON.parse(file.text()); } catch (e) { return null; }
    }
    function t(s) { return words !== null && words[s] !== undefined ? words[s] : s; }
    function f(s, a, b) { return t(s).replace("%1", a).replace("%2", b); }

    FileView { id: file; path: root.en ? "" : Quickshell.shellPath("lang/hu.json"); blockLoading: true; printErrors: false }
}
