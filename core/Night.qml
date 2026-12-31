pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Night Shift: colour temperature and schedule. The helper (scripts/nightshift.py) only runs while it is on.
Singleton {
    id: root
    readonly property bool on: Prefs.o.night
    property bool peek: false                   // preview while dragging the slider, even when switched off
    property string error: ""
    property int fade: 1500                     // length of the next fade in ms
    readonly property bool want: on || peek
    readonly property int kelvin: Prefs.o.nightK

    function toggle() { root.fade = 1500; Prefs.o.night = !Prefs.o.night; }
    function setKelvin(k) {
        Prefs.o.nightK = k;
        if (!root.on) { root.fade = 300; root.peek = true; peekT.restart(); }
    }
    Timer { id: peekT; interval: 2200; onTriggered: { root.fade = 900; root.peek = false; } }

    // Slowly when its time comes, quickly after a change by hand or a restart
    Schedule { id: plan; name: "night"; onDue: (on, soft) => { root.fade = soft ? 20000 : 1500; if (root.on !== on) { root.by = "plan"; Prefs.o.night = on; } } }
    // --- Who switched it, for the island ---
    property string by: ""
    signal switched(string text, bool on)
    function tell() { root.switched(plan.say(root.on, root.by, root.end), root.on); root.by = ""; }
    onOnChanged: if (Prefs.ready) Qt.callLater(root.tell)
    readonly property string end: on && plan.active ? When.minutes(plan.to) : ""
    readonly property string start: !on && plan.active ? When.minutes(plan.from) : ""
    function wake() {}

    // --- Helper process ---
    function send() {
        if (proc.running) proc.write(root.want ? root.kelvin + " " + root.fade + "\n" : "off " + root.fade + "\n");
        root.fade = 1500;
    }
    onWantChanged: { if (want) root.error = ""; if (want && !proc.running) proc.running = true; else send(); }
    onKelvinChanged: if (want && proc.running) { fade = 250; send(); }
    Component.onCompleted: if (want && !proc.running) proc.running = true
    Process {
        id: proc
        command: ["python3", "-I", "-S", Quickshell.shellPath("scripts/nightshift.py")]
        stdinEnabled: true
        onStarted: root.send()
        stdout: SplitParser {
            onRead: l => {
                root.error = l === "busy" ? Tr.t("Another program controls the screen colours") : (l === "unsupported" ? Tr.t("Not supported by the compositor") : "");
                if (root.error !== "") Quickshell.execDetached(["notify-send", "-a", "milkyway-shell", "Night Shift", root.error]);
            }
        }
        // Restarts if it was switched back on while fading out, or after a crash; gives up if the compositor can't do it
        onExited: code => { if (root.want && code !== 3 && code !== 4) again.restart(); }
    }
    Timer { id: again; interval: 300; onTriggered: if (root.want && !proc.running) proc.running = true }
}
