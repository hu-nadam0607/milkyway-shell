import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core

// Dims, locks and turns the screen off after a while without input; on battery it can also put the computer to sleep. Off until switched on in Settings.
// Niri does the counting (ext-idle-notify), so waiting costs nothing. Programs can ask it to wait, as video players do.
Scope {
    id: iw
    property bool gameMode: false
    readonly property int unit: 60       // seconds in a minute of the settings
    readonly property bool playing: Mpris.players.values.some(p => p.isPlaying)
    readonly property bool fullscreen: ToplevelManager.activeToplevel !== null && ToplevelManager.activeToplevel.fullscreen
    readonly property bool held: Awake.on || (Prefs.o.idleMedia && playing) || (Prefs.o.idleFull && (fullscreen || gameMode))
    // A monitor goes silent if it is enabled while the shell is still loading, or if its time changes while it runs.
    // So they start a moment after loading, and again a moment after the last change of the times.
    property bool ready: false
    readonly property string times: Prefs.o.idleDim + " " + Prefs.o.idleLock + " " + Prefs.o.idleOff + " " + Prefs.o.idleSleep
    onTimesChanged: { iw.ready = false; settle.restart(); }
    Timer { id: settle; interval: 1000; running: true; onTriggered: iw.ready = true }
    readonly property bool active: ready && Prefs.o.idleOn && !held

    component Stage: IdleMonitor {
        property int minutes: 0
        property bool may: true
        enabled: iw.active && may && minutes > 0
        timeout: Math.max(1, minutes) * iw.unit
    }
    Stage { id: dim; minutes: Prefs.o.idleDim }
    Stage { minutes: Prefs.o.idleLock; onIsIdleChanged: if (isIdle) Quickshell.execDetached([Quickshell.shellPath("lock.sh")]) }
    // Niri turns the screens on again by itself at the first key or movement
    Stage { minutes: Prefs.o.idleOff; onIsIdleChanged: if (isIdle) Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"]) }

    // The time starts anew when the charger is pulled out
    Stage { may: Battery.there && !Battery.plugged; minutes: Prefs.o.idleSleep; onIsIdleChanged: if (isIdle) Quickshell.execDetached(["systemctl", "suspend"]) }

    // The dimming: a dark sheet that lets everything through and lifts at once when you are back
    readonly property bool dimmed: dim.enabled && dim.isIdle
    onDimmedChanged: { if (dimmed) { lift.stop(); sheet.activeAsync = true; } else lift.restart(); }
    Timer { id: lift; interval: 300; onTriggered: sheet.active = false }       // by the clock: animations stand still under the lock screen
    LazyLoader {
        id: sheet
        Variants {
            model: Quickshell.screens
            PanelWindow {
                required property var modelData
                screen: modelData
                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "milkyway-dim"
                mask: Region {}
                Rectangle {
                    anchors.fill: parent
                    color: "#000000"
                    opacity: iw.dimmed && ready ? 0.65 : 0
                    property bool ready: false
                    Component.onCompleted: ready = true
                    Behavior on opacity { NumberAnimation { duration: iw.dimmed ? 1500 : 220; easing.type: Easing.InOutQuad } }
                }
            }
        }
    }
}
