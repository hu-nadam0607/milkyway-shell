//@ pragma Env QSG_RHI_DISABLE_DISK_CACHE=1
// Above: Qt would save its pipelines each time a window goes and wait for the disk meanwhile. After sleep that kept the lock screen away
// for seconds, until a hard disk had spun up. The graphics driver has a cache of its own, so starting takes no longer.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.lock
import qs.core

// Lock screen, started by lock.sh. Niri keeps the session locked until PAM accepts the password.
ShellRoot {
    id: root
    settings.watchFiles: false

    property bool leaving: false
    readonly property string shellPath: Quickshell.env("MILKYWAY_SHELL") || ""
    function tellShell(fn) { Quickshell.execDetached(["quickshell", "ipc", "--any-display", "-p", root.shellPath, "call", "milkyway", fn]); }

    FileView {
        id: mark
        path: Quickshell.env("MILKYWAY_LOCK_MARK") || (Quickshell.env("XDG_RUNTIME_DIR") + "/milkyway-lock.ok")
        blockWrites: true
        printErrors: false
    }

    FileView {
        id: up
        path: Quickshell.env("MILKYWAY_LOCK_UP") || ""
        printErrors: false
    }

    LockAuth {
        id: lockAuth
        // Right password: play the exit while the shell prepares its reveal underneath the lock
        onUnlocked: {
            if (root.leaving) return;
            root.leaving = true;
            root.tellShell("unlockPrepare");
            outro.start();
            outroGuard.start();
        }
    }

    property real outroProg: 0
    NumberAnimation { id: outro; target: root; property: "outroProg"; from: 0; to: 1; duration: 720; easing.type: Easing.InOutSine; onFinished: root.finish() }
    // Should the animation ever get stuck, unlock anyway
    Timer { id: outroGuard; interval: 1300; onTriggered: root.finish() }
    property bool finished: false
    function finish() {
        if (root.finished) return;
        root.finished = true;
        mark.setText("ok");
        root.tellShell("unlockGo");
        lock.locked = false;
        Qt.quit();
    }

    WlSessionLock {
        id: lock
        locked: true
        onSecureStateChanged: if (secure && up.path !== "") up.setText("up")
        WlSessionLockSurface {
            color: Theme.glass(1)
            LockView {
                anchors.fill: parent
                auth: lockAuth
                outro: root.outroProg
                leaving: root.leaving
                instant: Quickshell.env("MILKYWAY_LOCK_NOW") === "1"
                shot: Quickshell.screens.length === 1 ? (Quickshell.env("MILKYWAY_LOCK_SHOT") || "") : ""
            }
        }
    }
}
