pragma Singleton
import QtQuick
import Quickshell

// The one sound of the shell: for messages of programs and for news in the island. Nothing runs between two of them.
Singleton {
    id: root
    property real output: 1                     // volume of the speaker, 0 while it is muted (set by shell.qml)
    property double last: 0

    function play() {
        const now = Date.now();
        if (!Prefs.ready || !Prefs.o.notifSound || Prefs.o.dnd || now - root.last < 4000) return;      // a crowd of them is one piece of news
        root.last = now;
        root.ring();
    }
    function ring() {
        if (root.output <= 0) return;
        // Turned down far, it still has to be heard; turned up, it needn't shout
        const v = Prefs.o.notifLoud / 100 * Math.max(0.35, Math.min(1, 1.1 - 0.75 * root.output));
        Quickshell.execDetached(["pw-play", "--media-role", "Notification", "-P", "{ state.restore-props = false }", "--volume", v.toFixed(3), Quickshell.shellPath("assets/sounds/notify.oga")]);
    }
}
