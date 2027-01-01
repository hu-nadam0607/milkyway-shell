import QtQuick
import Quickshell
import qs.core

// Changes the wallpaper by itself: with the theme, if each has one of its own, and after a while. Both are off until somebody
// switches them on. Nothing runs for it except the minute tick of the clock, and that only while it is needed.
Scope {
    id: pl
    required property var layer          // WallpaperLayer
    property bool wait: false            // not now: the picker is open, or a film fills the screen
    readonly property point middle: layer.bar ? Qt.point(layer.bar.scrW / 2, layer.bar.scrH / 2) : Qt.point(0, 0)

    // --- With the theme. On "auto" the theme follows the wallpaper, so there it can't be the other way round ---
    readonly property string scheme: Prefs.ready ? Prefs.o.scheme : ""
    property string seen: ""
    onSchemeChanged: {
        const first = pl.seen === "";
        pl.seen = pl.scheme;
        if (first || !Prefs.o.wpPair) return;
        const path = pl.scheme === "light" ? Prefs.o.wpDay : pl.scheme === "dark" ? Prefs.o.wpNight : "";
        if (path !== "") pl.layer.apply(path, pl.middle.x, pl.middle.y);
    }

    // --- After a while, counted from the last change, whoever made it ---
    readonly property bool timed: Prefs.ready && Prefs.o.wpEvery > 0
    property string was: ""
    Connections {
        target: pl.layer
        function onCurrentChanged() {
            if (pl.was !== "" && pl.was !== pl.layer.current) pl.mark();
            pl.was = pl.layer.current;
        }
    }
    function mark() { Prefs.o.wpSince = Math.floor(Date.now() / 1000); }
    onTimedChanged: if (timed && Prefs.o.wpSince === 0) mark()
    function check() {
        if (!pl.timed || pl.wait || Theme.lean || pl.layer.busy || pl.layer.current === "") return;
        const now = new Date(Date.now() + 1500), since = new Date(Prefs.o.wpSince * 1000);
        // Daily means a new one every morning, not at the minute it was switched on
        const due = Prefs.o.wpEvery >= 1440 ? now.toDateString() !== since.toDateString() : now - since >= Prefs.o.wpEvery * 60000;
        if (!due) return;
        pl.mark();                       // also if there is no other picture, so it isn't looked for every minute
        pl.layer.random(pl.middle.x, pl.middle.y, Prefs.o.wpFolder);
    }
    SystemClock { enabled: pl.timed; precision: SystemClock.Minutes; onDateChanged: pl.check() }
}
