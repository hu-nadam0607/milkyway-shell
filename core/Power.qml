pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// Power modes (power-profiles-daemon, or tuned in its place). It reports changes by itself, nothing is polled.
Singleton {
    id: root

    // --- Modes ---
    property var modes: []                      // what this computer can do, in the order they are shown; empty: no daemon
    readonly property bool able: modes.length > 1
    readonly property string mode: PowerProfiles.profile === PowerProfile.PowerSaver ? "power-saver" : PowerProfiles.profile === PowerProfile.Performance ? "performance" : "balanced"
    readonly property string slowed: {          // why the fastest isn't as fast as it could be
        if (mode !== "performance") return "";
        const r = PowerProfiles.degradationReason;
        return r === PerformanceDegradationReason.LapDetected ? Tr.t("Slowed down: the computer is on a lap") : r === PerformanceDegradationReason.HighTemperature ? Tr.t("Slowed down: it is too hot") : "";
    }
    property string asked: ""
    signal switched(string mode)                // by our own buttons, once it is really so
    function set(m) {
        if (!root.modes.includes(m) || m === root.mode) return;
        root.asked = m;
        PowerProfiles.profile = m === "power-saver" ? PowerProfile.PowerSaver : m === "performance" ? PowerProfile.Performance : PowerProfile.Balanced;
    }
    onModeChanged: if (asked === mode) { asked = ""; root.switched(mode); }
    function name(m) { return m === "power-saver" ? Tr.t("Power saver") : m === "performance" ? Tr.t("Performance") : Tr.t("Balanced"); }
    function icon(m) { return m === "power-saver" ? "󰌪" : m === "performance" ? "󰓅" : "󰗑"; }
    function about(m) {
        return m === "power-saver" ? Tr.t("Slower and cooler; the battery lasts longer") : m === "performance" ? Tr.t("As fast as it goes; warmer and hungrier") : Tr.t("Fast when needed, thrifty otherwise");
    }

    // The daemon has to be asked once which modes there are
    function wake() { ask.running = true; }
    Process {
        id: ask
        command: ["busctl", "--system", "--json=short", "get-property", "org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles", "org.freedesktop.UPower.PowerProfiles", "Profiles"]
        stdout: StdioCollector {
            onStreamFinished: {
                let there = [];
                try { there = JSON.parse(this.text).data.map(p => p.Profile.data); } catch (e) {}
                root.modes = ["power-saver", "balanced", "performance"].filter(m => there.includes(m));
            }
        }
    }
}
