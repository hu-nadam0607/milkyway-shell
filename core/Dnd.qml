pragma Singleton
import QtQuick
import Quickshell

// Do not disturb, by schedule or for an hour. Whether it is on is Prefs.o.dnd, which anybody may switch.
Singleton {
    id: root
    // When it will be over, as text; empty if only by hand
    readonly property string end: !Prefs.o.dnd ? "" : Prefs.o.dndUntil > 0 ? When.time(new Date(Prefs.o.dndUntil * 60000)) : plan.active ? When.minutes(plan.to) : ""
    readonly property string start: !Prefs.o.dnd && plan.active ? When.minutes(plan.from) : ""

    function wake() {}                          // something has to ask for a singleton before it exists

    // The hour ends where the schedule mutes anyway, but not where that ends: it was asked for later
    Schedule {
        id: plan
        name: "dnd"
        onDue: on => {
            if (on) { Prefs.o.dndUntil = 0; Prefs.o.dnd = true; }
            else if (!root.counting()) Prefs.o.dnd = false;
        }
    }

    // --- For an hour ---
    // The end is saved as a time of day and not counted down, so sleep or a restart makes no difference
    function hour() {
        Prefs.o.dndUntil = Math.ceil(Date.now() / 60000) + 60;
        Prefs.o.dnd = true;
    }
    function counting() {
        const left = Prefs.o.dndUntil - (Date.now() + 1500) / 60000;
        return left > 0 && left < 62;           // more can only come from a clock that was set back
    }
    function check() { if (Prefs.ready && Prefs.o.dndUntil > 0 && !root.counting()) { Prefs.o.dndUntil = 0; Prefs.o.dnd = false; } }
    SystemClock { enabled: Prefs.o.dndUntil > 0; precision: SystemClock.Minutes; onDateChanged: root.check() }
    Connections { target: Prefs; function onReadyChanged() { root.check(); } }
    Connections { target: Prefs.o; function onDndChanged() { if (Prefs.ready && !Prefs.o.dnd) Prefs.o.dndUntil = 0; } }     // lifted by hand
    Component.onCompleted: check()
}
