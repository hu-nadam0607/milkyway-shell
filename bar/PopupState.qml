import QtQuick
import qs.core

// Which panel is open under the bar's icons, and the timing for opening it on hover.
// Moving to a neighbouring icon while a panel is open slides it over there.
Item {
    id: ps
    property string kind: ""          // media, audio, wifi, bt, tray:<n>, or empty
    property real anchorX: 0
    property bool byHover: false
    property bool held: false         // typing, dragging: don't close under the user's hands
    signal opening()

    property var _zone: null          // the icon currently under the pointer
    property string _nextKind: ""
    property real _nextX: 0

    function show(kind, centerX, hover) {
        closeTimer.stop();
        ps.opening();
        ps.byHover = Boolean(hover);
        ps.anchorX = centerX;
        ps.kind = kind;
    }
    function toggle(kind, centerX) {
        if (ps.kind === kind && !ps.byHover) { closeTimer.stop(); ps.kind = ""; }
        else ps.show(kind, centerX, false);
    }
    function enter(zone, kind, centerX) {
        ps._zone = zone;
        closeTimer.stop();
        openTimer.stop();                    // on the way back from a neighbour that was about to open
        if (ps.kind === kind) return;
        ps._nextKind = kind;
        ps._nextX = centerX;
        openTimer.interval = Theme.hoverMs + (ps.kind !== "" ? 0 : Prefs.o.hoverWait);
        openTimer.restart();
    }
    function leave(zone) {
        if (ps._zone !== zone) return;       // already on the next icon
        ps._zone = null;
        openTimer.stop();
        ps.scheduleClose();
    }
    function scheduleClose() { if (ps.byHover && !ps.held) closeTimer.restart(); }
    function cancelClose() { closeTimer.stop(); }

    Timer { id: openTimer; onTriggered: ps.show(ps._nextKind, ps._nextX, true) }
    Timer { id: closeTimer; interval: 280; onTriggered: if (ps._zone === null) ps.kind = "" }
}
