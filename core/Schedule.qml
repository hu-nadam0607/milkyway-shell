import QtQuick
import Quickshell

// Something that goes on and off by itself every day. Each user of it has its own settings, all beginning with "name":
// ...Auto, ...From and ...To (minutes since midnight), and ...Mark, the last time that was carried out.
// It only acts at the two times; whatever is switched by hand in between lasts until the next one.
Scope {
    id: root
    required property string name
    signal due(bool on, bool soft)              // soft: the time has just come, as opposed to catching up with it

    readonly property bool auto: Prefs.o[name + "Auto"]
    readonly property int from: Prefs.o[name + "From"]
    readonly property int to: Prefs.o[name + "To"]
    readonly property bool active: auto && from !== to
    property bool live: false                   // the settings are there, and what changes from now on was changed by somebody

    // The last time we passed: { on, key }. The key is saved, so it fires exactly once even after sleep or a restart.
    function lastEdge(now) {
        const m = now.getHours() * 60 + now.getMinutes();
        const ago = t => (m - t + 1440) % 1440;
        const isOn = ago(root.from) < ago(root.to), t = isOn ? root.from : root.to;
        const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() - (t > m ? 1 : 0));
        return { on: isOn, key: Qt.formatDate(d, "yyyyMMdd") + "-" + root.from + "-" + root.to + (isOn ? "-on" : "-off") };
    }
    function check(soft) {
        if (!root.live || !root.active) return;
        // The minute tick may come a few milliseconds early; without the margin we'd be a minute late
        const e = root.lastEdge(new Date(Date.now() + 1500));
        if (e.key === Prefs.o[root.name + "Mark"]) return;
        Prefs.o[root.name + "Mark"] = e.key;
        root.due(e.on, soft);
    }
    // What the island says about a switch. "by" is what did it: "plan", "hour", or nothing for a hand.
    function say(on, by, end) {
        if (!on) return by === "plan" ? Tr.t("Off by schedule") : by === "hour" ? Tr.t("Off, the hour is over") : Tr.t("Off by hand");
        return (by === "plan" ? Tr.t("On by schedule") : by === "hour" ? Tr.t("On for 1 hour") : Tr.t("On by hand")) + (end !== "" ? "  •  " + Tr.f("until %1", end) : "");
    }
    function begin() { root.live = true; root.check(false); }

    onAutoChanged: if (live) { if (auto) Prefs.o[name + "Mark"] = ""; settle.restart(); }
    onFromChanged: if (live) settle.restart()
    onToChanged: if (live) settle.restart()
    Timer { id: settle; interval: 600; onTriggered: root.check(false) }
    SystemClock { enabled: root.live && root.active; precision: SystemClock.Minutes; onDateChanged: root.check(true) }
    Connections { target: Prefs; function onReadyChanged() { root.begin(); } }
    Component.onCompleted: if (Prefs.ready) begin()
}
