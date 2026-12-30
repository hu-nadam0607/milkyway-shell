import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Writes the look of the desktop: glass (opacity, blur) and accent colours. Both show at once and are saved in the background.
Scope {
    id: sw
    signal failed(string text)

    // --- Glass: previewed while the slider moves, saved when it settles ---
    property bool _dirty: false
    function setGlass(opacity, blur) {
        Theme.glassEditing = true;
        Theme.glassOpacity = opacity;
        Theme.glassBlur = blur;
        _dirty = true;
        settle.restart();
    }
    Timer {
        id: settle
        interval: 400
        onTriggered: {
            if (glass.running) return;       // restarted when the current save is done
            sw._dirty = false;
            const blur = Theme.glassBlur < 0.01 ? "off" : String(Math.max(2, Math.round(Theme.glassBlur * 100)));
            glass.command = ["python3", Quickshell.shellPath("scripts/style.py"), "set", Theme.glassOpacity.toFixed(2), blur];
            glass.running = true;
        }
    }
    Process {
        id: glass
        onExited: code => {
            if (code !== 0) sw.failed(Tr.t("Nem sikerült elmenteni a megjelenést"));
            if (sw._dirty) settle.restart(); else Theme.glassEditing = false;
        }
    }

    // --- Accent: wallpapers.py also fades Niri's borders along. With quick clicks the last one wins. ---
    property var _next: null
    function setAccent(args) { _next = args; if (!accent.running) _run(); }
    function _run() {
        const args = _next;
        _next = null;
        accent.command = ["python3", Quickshell.shellPath("scripts/wallpapers.py"), "accent"].concat(args, [String(Theme.wpColorMs)]);
        accent.running = true;
    }
    Process {
        id: accent
        onExited: code => {
            if (code !== 0) sw.failed(Tr.t("Nem sikerült átállítani a színt"));
            if (sw._next !== null) sw._run();
        }
    }
}
