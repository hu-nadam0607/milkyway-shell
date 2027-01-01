import QtQuick
import QtQuick.Window
import qs.core

// One clock for the scrolling title and the visualiser: every second frame at 75 Hz.
// Running them off separate animations would redraw the bar twice as often.
//
// Under a fullscreen window or the lock screen the compositor stops asking for frames (one a second at most).
// We notice that, let the visualiser go, and only check back four times a second until the bar shows again.
Item {
    id: tk
    property Item window: null
    property bool playing: false
    property alias running: timer.running
    property bool covered: false
    signal tick(real dt)

    property int _ticks: 0
    property int _frames: 0
    readonly property var _win: window ? window.Window.window : null
    Connections { target: tk._win; enabled: tk.playing; function onFrameSwapped() { tk._frames++; } }

    Timer {
        id: timer
        property real last: 0
        interval: tk.covered ? 250 : Theme.calm ? 53 : 26
        repeat: true
        onRunningChanged: { last = Date.now(); tk.covered = false; tk._ticks = 0; tk._frames = 0; }
        onTriggered: {
            const now = Date.now(), dt = Math.min(0.08, (now - last) / 1000);
            last = now;
            tk.watch();
            tk.tick(dt);
        }
    }

    function watch() {
        // With silence and no title nothing changes on the bar, so ask for a frame now and then to have something to count
        if (covered || _ticks % 10 === 0) _win.update();
        if (covered) {
            _ticks = _frames > 0 ? _ticks + 1 : 0;
            _frames = 0;
            if (_ticks >= 3) { covered = false; _ticks = 0; }
        } else if (++_ticks >= 76) {          // about two seconds
            covered = _frames <= 4;
            _ticks = 0;
            _frames = 0;
        }
    }
}
