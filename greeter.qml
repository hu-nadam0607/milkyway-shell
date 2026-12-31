import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.greeter

// Login screen, in the look of the lock screen. greetd starts it as a user of its own, inside a Niri that shows nothing else.
// "milkyway greeter" opens it in a window to try: there the password is checked, but nothing is started.
ShellRoot {
    id: root
    settings.watchFiles: false
    property bool shown: false
    readonly property bool trial: Quickshell.env("MILKYWAY_TRIAL") === "1"

    GreeterData { id: about }
    GreeterAuth {
        id: login
        trial: root.trial
        user: about.user
        onUnlocked: outro.start()
        onFailed: root.outroProg = 0       // also when the session can't be started: the box has to come back
    }
    // Tells scripts/greeter-start.sh that one can log in
    FileView { id: mark; path: Quickshell.env("MILKYWAY_GREETER_MARK") || ""; printErrors: false }
    Timer {
        interval: 300; running: !root.trial && login.available && about.user !== "" && about.sessions.length > 0 && (root.shown || Quickshell.screens.length === 0)      // the monitor may be off
        onTriggered: mark.setText("ok")
    }
    property real outroProg: 0
    NumberAnimation {
        id: outro
        target: root; property: "outroProg"; from: 0; to: 1; duration: 720; easing.type: Easing.InOutSine
        onFinished: {
            about.remember();
            if (root.trial) Qt.quit(); else login.launch(about.session);
        }
    }

    LazyLoader {
        active: root.trial
        FloatingWindow {
            title: "milkyway greeter"
            implicitWidth: 1280; implicitHeight: 800
            color: Theme.glass(1)
            onVisibleChanged: if (!visible) Qt.quit()
            GreeterView { anchors.fill: parent; info: about; auth: login; outro: root.outroProg; trial: true }
        }
    }
    Variants {
        model: root.trial ? [] : Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool main: modelData === (Quickshell.screens.find(s => s.name === Prefs.o.mainScreen) || Quickshell.screens[0])
            screen: modelData
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            color: Theme.glass(1)
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "milkyway-greeter"
            WlrLayershell.keyboardFocus: win.main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            GreeterView { anchors.fill: parent; info: about; auth: login; outro: root.outroProg; main: win.main; onReadyChanged: if (ready && win.main) root.shown = true }
        }
    }
}
