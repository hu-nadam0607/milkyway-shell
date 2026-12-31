import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.core
import qs.frame

// Wallpaper picker, growing out of its tab on the left edge with an endless row of slanted cards.
Scope {
    id: root

    property var bar: null
    property bool open: false
    property bool byHover: false
    property bool hoverAllowed: true
    property var all: []
    property string filter: "all"        // all | image | video
    property string query: ""
    property string active: ""           // the wallpaper in use
    readonly property var items: {
        const q = root.query.toLowerCase();
        return root.all.filter(w => (root.filter === "all" || (root.filter === "video") === w.video)
                                    && (q === "" || w.name.toLowerCase().indexOf(q) !== -1));
    }
    readonly property int count: items.length
    property int index: 0                // any integer, the row wraps around
    readonly property int selected: count > 0 ? ((index % count) + count) % count : 0
    readonly property var item: count > 0 ? items[selected] : null
    readonly property real pos: posM.value
    Morph { id: posM; to: root.index; response: 0.42; damping: 0.90; epsilon: 0.0005; instant: !root.animate }
    property bool animate: true

    // The border already takes on the colours of the selected picture while browsing
    property color c1: item && item.c1 ? rgb(item.c1) : (bar ? bar.accentColor : Theme.accent)
    property color c2: item && item.c2 ? rgb(item.c2) : (bar ? bar.accent2Color : Theme.accent)
    Behavior on c1 { ColorAnimation { duration: Theme.ms(320); easing.type: Easing.OutCubic } }
    Behavior on c2 { ColorAnimation { duration: Theme.ms(320); easing.type: Easing.OutCubic } }
    function rgb(c) { return Qt.rgba(c[0] / 255, c[1] / 255, c[2] / 255, 1); }
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    signal applyRequested(string path, real ox, real oy)
    signal randomRequested(real ox, real oy)
    signal opened()

    function jumpTo(path) {
        const i = root.items.findIndex(w => w.path === path);
        root.animate = false;
        root.index = i >= 0 ? i : 0;
        root.animate = true;
    }
    function openPicker(hover) {
        root.byHover = Boolean(hover);
        root.query = "";
        root.filter = "all";
        root.opened();
        root.open = true;
        root.jumpTo(root.active);
        listProc.running = true;
        keys.forceActiveFocus();
    }
    function closePicker() { root.open = false; }
    function toggle() { if (root.open) closePicker(); else openPicker(false); }
    function applySelected() {
        if (!root.item) return;
        root.applyRequested(root.item.path, win.panelX + strip.x + strip.width / 2, win.topOnScreen + strip.y + strip.height / 2);
        root.closePicker();
    }
    function setFilter(f) { const keep = root.item ? root.item.path : ""; root.filter = f; root.jumpTo(keep); }

    readonly property string helper: Quickshell.shellPath("scripts/wallpapers.py")
    Process {
        id: listProc
        running: true
        command: ["python3", root.helper, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                let l = [];
                try { l = JSON.parse(this.text); } catch (e) { return; }
                if (JSON.stringify(l) !== JSON.stringify(root.all)) {
                    const keep = root.item ? root.item.path : root.active;
                    root.all = l;
                    root.jumpTo(keep);
                }
                if (l.some(w => w.thumb === "" || !w.c1) && !warmProc.running) warmProc.running = true;
            }
        }
    }
    Process {
        id: warmProc
        command: ["python3", root.helper, "warm"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const e = JSON.parse(line);
                    const keep = root.item ? root.item.path : "";
                    root.all = root.all.map(w => w.path === e.path ? e : w);
                    if (keep !== "" && root.item && root.item.path !== keep) root.jumpTo(keep);
                } catch (e) {}
            }
        }
    }

    PanelWindow {
        id: win
        screen: root.bar ? root.bar.screen : null
        visible: root.open || win.p > 0
        anchors { left: true; bottom: true }
        implicitWidth: win.targetW + 80
        implicitHeight: win.targetH + 60
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "milkyway-wallpapers"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        readonly property real scrW: root.bar ? root.bar.scrW : 2560
        readonly property real scrH: root.bar ? root.bar.scrH : 1080
        readonly property real frameW: root.bar ? root.bar.frameW : 8
        readonly property real innerR: root.bar ? root.bar.innerR : 14
        readonly property real targetW: Math.min(1640, win.scrW - 200)
        readonly property real targetH: 348
        readonly property real panelX: win.frameW
        readonly property real topOnScreen: win.scrH - win.frameW - win.targetH

        readonly property real prog: progM.value
        Morph { id: progM; to: root.open && win.backingWindowVisible ? 1.0 : 0.0; response: to > 0 ? 0.48 : 0.36; damping: to > 0 ? 0.86 : 1.0 }
        readonly property real p: Math.max(0.0, prog)
        // From the tab (which floats a little above the corner) to a panel that rests on the bottom edge
        readonly property bool tabbed: Prefs.o.wpTab         // without the tab it comes out of the bare frame at the same place
        readonly property real tabOut: win.tabbed && root.bar ? root.bar.notifTabOut : 0
        readonly property real tabH: root.bar ? root.bar.notifTabH : 44
        readonly property real tabBottom: win.botY - win.innerR + 12 - (76 - win.tabH) / 2
        readonly property real q: win.p < 1 ? win.p * (2 - win.p) : win.p          // height leads, width follows
        readonly property real grown: Math.min(1, win.p * 3)
        Binding { target: root.bar; when: root.bar !== null; property: "wallpapersShown"; value: win.p > 0.003 }
        readonly property real dw: win.tabOut + (win.targetW - win.tabOut) * win.p
        readonly property real dh: win.botY - win.topY
        readonly property real fl: Math.min(7 + 13 * win.grown, win.tabbed ? 20 : dw * 0.45)     // curves towards the frame
        readonly property real cr: Math.min(8 + 16 * win.grown, win.tabbed ? 24 : dw * 0.45)     // outer corner
        readonly property real botY: win.height - win.frameW
        readonly property real topY: (win.tabBottom - win.tabH) + (win.botY - win.targetH - win.tabBottom + win.tabH) * win.q
        readonly property real bottomY: win.tabBottom + 60 * win.grown
        readonly property real rx: win.frameW + win.dw
        readonly property bool shown: win.p > 0.002

        mask: Region {
            x: 0
            y: win.botY - win.targetH
            width: root.open ? win.frameW + win.targetW : 0
            height: root.open ? win.targetH + win.frameW : 0
        }

        HoverHandler { id: winHover }
        readonly property bool atEdge: root.bar !== null && root.bar.wallpapersHovered
        readonly property bool inside: winHover.hovered || win.atEdge
        onInsideChanged: if (inside) leaveTimer.stop(); else if (root.open && root.byHover) leaveTimer.restart()
        EdgeOpen {
            enabled: Prefs.o.edgeWallpaper
            atEdge: win.atEdge; allowed: root.hoverAllowed; open: root.open
            overEdge: winHover.hovered && winHover.point.position.x <= win.frameW + win.tabOut && winHover.point.position.y >= win.tabBottom - win.tabH - 16
            onOpenRequested: root.openPicker(true)
        }
        // Opened by the mouse: closes once you've been away for a while
        Timer { id: leaveTimer; interval: 700; onTriggered: if (!win.inside && root.byHover) root.closePicker() }

        MorphSurface {
            anchors.fill: parent
            bar: root.bar
            sx: 0
            sy: win.scrH - win.height
            edgeLeft: win.frameW
            edgeBottom: win.botY
            box: Qt.rect(-300, win.topY, 300 + win.rx, win.bottomY - win.topY)
            fillet: win.fl
            corner: win.cr
            amount: win.tabbed ? 1 : Math.min(1, win.dw / 12)
            reach: !root.bar ? 40 : (win.tabbed ? root.bar.tabReach + (root.bar.shadowReach - root.bar.tabReach) * Math.min(1, win.p * 4) : root.bar.shadowReach)
            c1: root.c1
            c2: root.c2
        }

        // Fades out where the cards take over
        WallpaperIcon {
            visible: opacity > 0
            scale: win.tabbed ? 1 : 0.7
            opacity: 1 - Math.min(1, win.p * 4)
            x: win.rx - (win.frameW + win.tabOut + width) / 2
            y: win.tabBottom - win.tabH / 2 - height / 2
            bar: root.bar
            lit: true
        }

        Item {
            id: clipBox
            x: win.frameW
            y: win.topY
            width: win.dw
            height: win.dh
            clip: true
            visible: win.shown

            FocusScope {
                id: keys
                width: win.targetW
                height: win.targetH
                y: 0
                focus: true
                opacity: Math.max(0, Math.min(1, (win.prog - 0.25) / 0.6))

                Keys.onPressed: event => {
                    event.accepted = true;
                    const k = event.key;
                    if (k === Qt.Key_Escape) { if (root.query !== "") { root.query = ""; root.jumpTo(root.active); } else root.closePicker(); }
                    else if (k === Qt.Key_Right) root.index++;
                    else if (k === Qt.Key_Left) root.index--;
                    else if (k === Qt.Key_PageDown) root.index += 5;
                    else if (k === Qt.Key_PageUp) root.index -= 5;
                    else if (k === Qt.Key_Tab) root.setFilter(root.filter === "all" ? "image" : (root.filter === "image" ? "video" : "all"));
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter) root.applySelected();
                    else if (k === Qt.Key_Backspace) { root.query = root.query.slice(0, -1); root.jumpTo(root.active); }
                    else if (event.modifiers & Qt.ControlModifier) { if (k === Qt.Key_R) keys.random(); }
                    else if (event.text.length === 1 && event.text >= " ") { root.query += event.text; root.jumpTo(""); }
                    else event.accepted = false;
                }
                function random() { root.randomRequested(win.panelX + win.targetW - 80, win.topOnScreen + 34); root.closePicker(); }

                PickerHeader { anchors.fill: parent; picker: root; onRandomClicked: keys.random() }
                PickerStrip { id: strip; y: 62; width: parent.width; height: 232; picker: root; live: win.shown }
                PickerFooter { anchors.horizontalCenter: parent.horizontalCenter; y: 308 }
            }
        }
    }
}
