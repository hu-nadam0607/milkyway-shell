import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Decides when the welcome screen shows: once per login, if the user wants it. The screen itself
// only exists while it can be seen.
Scope {
    id: w
    required property var bar
    property bool open: false
    signal opening()

    function show() { w.opening(); w.open = true; loader.activeAsync = true; }
    function close() { w.open = false; }

    // Remembers which Niri session was greeted, so restarting the shell doesn't greet again
    readonly property string session: Quickshell.env("NIRI_SOCKET") || "?"
    FileView {
        id: greeted
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/milkyway-welcome"
        blockLoading: true
        printErrors: false
    }
    Component.onCompleted: {
        if (greeted.text().trim() === w.session) return;
        greeted.setText(w.session);
        hello.start();
    }
    // Lets the wallpaper and the bar arrive first. Prefs is only asked here: any earlier it may still hold the defaults
    Timer { id: hello; interval: 1200; onTriggered: if (Prefs.o.welcome) w.show() }

    LazyLoader {
        id: loader
        WelcomePanel {
            bar: w.bar
            open: w.open
            onCloseRequested: w.close()
            onGone: Qt.callLater(() => { if (!w.open) loader.active = false; })
        }
    }
}
