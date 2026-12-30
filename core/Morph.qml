import QtQuick

// A spring solved in closed form with the time that really passed, so it is smooth at any
// refresh rate. (Qt's own SpringAnimation advances in fixed 16 ms steps.)
// Keeps its momentum when the target changes halfway.
QtObject {
    id: m
    property real to: 0
    property real value: 0
    property real velocity: 0
    property real response: 0.40     // roughly how long it takes to arrive, in seconds
    property real damping: 0.86      // 1 = no overshoot
    property real epsilon: 0.001     // close enough to stop
    property bool instant: false     // jump there
    property bool ready: false

    Component.onCompleted: { value = to; ready = true; }
    onToChanged: {
        if (!ready || instant || Theme.lean) { value = to; velocity = 0; clock.running = false; }
        else clock.running = true;
    }

    property FrameAnimation clock: FrameAnimation {
        running: false
        onTriggered: m.step(Math.max(0.001, Math.min(0.034, frameTime)))
    }

    function step(dt) {
        const w = 2 * Math.PI / (response * Prefs.timeK), z = Math.max(0.35, Math.min(0.999, 1 - (1 - damping) * Prefs.o.bounce / 100)), wd = w * Math.sqrt(1 - z * z);
        const x = value - to, b = (velocity + z * w * x) / wd;
        const e = Math.exp(-z * w * dt), c = Math.cos(wd * dt), s = Math.sin(wd * dt);
        const nx = e * (x * c + b * s);
        velocity = e * (wd * (b * c - x * s) - z * w * (x * c + b * s));
        if (Math.abs(nx) < epsilon && Math.abs(velocity) < epsilon * 20) {
            velocity = 0;
            value = to;
            clock.running = false;
        } else value = to + nx;
    }
}
