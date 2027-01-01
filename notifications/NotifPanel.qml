import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core
import qs.frame

// Notification panel, growing out of the right edge (Mod+N, or by moving the mouse there). Same list as on the lock screen.
PanelWindow {
    id: win

    required property var bar
    property bool open: false
    property var items: []            // newest first
    property bool byHover: false      // opened by the mouse: closes when it leaves
    property bool hoverAllowed: true
    signal hoverOpenRequested()
    signal closeRequested()
    signal removeRequested(string key)
    signal removeGroupRequested(string app)
    signal clearRequested()
    signal activateRequested(string key)
    signal pressRequested(var action)
    property var buttonsOf: key => []

    screen: win.bar.screen
    visible: win.open || win.p > 0
    anchors { top: true; bottom: true; right: true }
    implicitWidth: win.targetW + 80
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "milkyway-notifs"
    WlrLayershell.keyboardFocus: !win.open ? WlrKeyboardFocus.None : (win.byHover ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive)

    readonly property real targetW: 420
    readonly property real headH: 62
    readonly property real footH: 66
    readonly property real maxH: Math.min(900, win.bar.scrH - 150)
    readonly property real targetH: Math.max(250, Math.min(win.maxH, win.headH + win.footH + list.contentHeight))
    // The panel starts out as the tab on the edge and carries its icon along. Waiting for the window
    // to be on screen keeps the first frames of the spring from being lost.
    readonly property bool tabbed: Prefs.o.notifTab       // without the tab it comes out of the bare frame at the same place
    readonly property real restW: win.tabbed ? win.bar.notifTabOut : 0
    readonly property bool lit: lm.count > 0 || win.bar.rightEdgeHovered
    readonly property real tone: win.lit || !win.tabbed ? 1 : 1 + 1.2 * Math.max(0, 1 - win.p * 4)
    Binding { target: win.bar; property: "notifPanelShown"; value: win.p > 0.003 }
    Morph { id: openM; to: win.open && win.backingWindowVisible ? 1.0 : 0.0; response: to > 0 ? 0.46 : 0.36; damping: to > 0 ? 0.84 : 1.0 }
    Morph { id: heightM; to: win.targetH; epsilon: 0.05; response: 0.40; damping: 0.92; instant: openM.value < 0.02 }
    readonly property real p: Math.max(0, openM.value)
    readonly property real dw: win.restW + (win.targetW - win.restW) * win.p
    readonly property real dh: {
        const q = win.p < 1 ? win.p * (2 - win.p) : 1;       // height leads, width follows
        return win.bar.notifTabH + (heightM.value - win.bar.notifTabH) * q;
    }
    readonly property real rx: win.width - win.bar.frameW
    readonly property real cy: win.bar.barH + (win.bar.scrH - win.bar.barH) / 2

    mask: Region {
        x: win.rx - win.targetW
        y: win.cy - win.targetH / 2
        width: win.open ? win.targetW + win.bar.frameW : 0
        height: win.open ? win.targetH : 0
    }

    // --- Opening from the right edge ---
    // The frame is on the Top layer, below fullscreen windows, so it won't open over a game or a film
    readonly property bool inside: panelHover.hovered || win.bar.rightEdgeHovered
    onInsideChanged: if (inside) leaveTimer.stop(); else if (win.open && win.byHover) leaveTimer.restart()
    EdgeOpen {
        enabled: Prefs.o.edgeNotifs
        atEdge: win.bar.rightEdgeHovered; allowed: win.hoverAllowed; open: win.open
        overEdge: panelHover.hovered && panelHover.point.position.x >= win.rx - win.restW
        onOpenRequested: { win.byHover = true; win.hoverOpenRequested(); }
    }
    Timer { id: leaveTimer; interval: 700; onTriggered: if (!win.inside && win.byHover && !win.clearing) win.closeRequested() }
    HoverHandler { id: panelHover }

    property date now: new Date()
    Timer { interval: 15000; repeat: true; running: win.open; triggeredOnStart: true; onTriggered: win.now = new Date() }
    function ago(ms) {
        const m = Math.floor((win.now.getTime() - ms) / 60000);
        return m < 1 ? Tr.t("now") : (m < 60 ? m + Tr.t(" min ago") : (m < 1440 ? Math.floor(m / 60) + Tr.t(" h ago") : Math.floor(m / 1440) + Tr.t(" d ago")));
    }

    // Follow changes item by item, so the remaining cards can slide into place
    ListModel { id: lm }
    onItemsChanged: sync()
    Component.onCompleted: sync()
    function sync() {
        const wanted = win.piles(), keys = new Set(wanted.map(w => w.n.key));
        for (let i = lm.count - 1; i >= 0; i--) if (!keys.has(lm.get(i).key)) lm.remove(i);
        for (let i = 0; i < wanted.length; i++) {
            const n = wanted[i].n;
            let at = i;
            while (at < lm.count && lm.get(at).key !== n.key) at++;
            if (at >= lm.count) lm.insert(i, { key: n.key, app: n.app, summary: n.summary, body: n.body, time: n.time, icon: n.icon || "", pile: wanted[i].pile, spread: wanted[i].spread });
            else {
                if (at !== i) lm.move(at, i, 1);            // its pile has got something new and goes to the top
                if (lm.get(i).pile !== wanted[i].pile) lm.setProperty(i, "pile", wanted[i].pile);
                if (lm.get(i).spread !== wanted[i].spread) lm.setProperty(i, "spread", wanted[i].spread);
            }
        }
    }
    // Those of one program lie on a pile with the newest on top, which knows how many there are (pile); opened, they are all there.
    property var spreadApps: ({})
    function spread(app, on) { win.spreadApps = Object.assign({}, win.spreadApps, { [app]: on }); win.sync(); }
    readonly property bool grouped: Prefs.o.notifGroup
    onGroupedChanged: sync()
    function piles() {
        if (!win.grouped) return win.items.map(n => ({ n: n, pile: 1, spread: false }));
        const by = new Map();
        for (const n of win.items) { if (!by.has(n.app)) by.set(n.app, []); by.get(n.app).push(n); }
        const out = [];
        by.forEach((list, app) => {
            const open = list.length > 1 && Boolean(win.spreadApps[app]);
            (open ? list : list.slice(0, 1)).forEach((n, i) => out.push({ n: n, pile: i === 0 ? list.length : 1, spread: open }));
        });
        return out;
    }

    property bool clearing: false
    signal flyAll()
    function clearAll() {
        if (win.clearing || lm.count === 0) return;
        win.clearing = true;
        win.flyAll();
        clearTimer.restart();
    }
    Timer { id: clearTimer; interval: 620; onTriggered: { win.clearRequested(); win.clearing = false; } }

    onOpenChanged: if (!open) { win.byHover = false; leaveTimer.stop(); } else { win.spreadApps = {}; win.sync(); list.positionViewAtBeginning(); keys.forceActiveFocus(); }

    MorphSurface {
        anchors.fill: parent
        bar: win.bar
        sx: win.bar.scrW - win.width
        sy: 0
        edgeRight: win.rx
        box: Qt.rect(win.rx - win.dw, win.cy - win.dh / 2, win.dw + 300, win.dh)
        fillet: Math.min(7 + 15 * Math.min(1, win.p * 4), win.tabbed ? 22 : win.dw * 0.45)
        corner: Math.min(8 + 16 * Math.min(1, win.p * 4), win.tabbed ? 24 : win.dw * 0.45)
        amount: win.tabbed ? 1 : Math.min(1, win.dw / 12)
        reach: win.tabbed ? win.bar.tabReach + (win.bar.shadowReach - win.bar.tabReach) * Math.min(1, win.p * 4) : win.bar.shadowReach
        c1: Theme.dim(win.bar.accentColor, win.tone)
        c2: Theme.dim(win.bar.accent2Color, win.tone)
    }

    // Always the same distance behind the moving edge as on the tab; without one it first has to get there
    TabIcon {
        scale: win.tabbed ? 1 : 0.7 + 0.3 * Math.min(1, win.p * 4)
        x: win.rx - win.dw + (win.bar.frameW + (win.tabbed ? win.restW : win.bar.notifTabOut * Math.min(1, win.p * 4)) - width) / 2
        y: win.cy - height / 2
        bar: win.bar
        lit: win.lit || win.open
    }

    Item {
        x: win.rx - win.dw
        y: win.cy - win.dh / 2
        width: win.dw
        height: win.dh
        clip: true
        visible: win.dw > 1

        FocusScope {
            id: keys
            width: win.targetW
            height: parent.height
            focus: true
            opacity: Math.max(0, Math.min(1, (win.p - 0.25) / 0.6))
            Keys.onEscapePressed: win.closeRequested()

            Row {
                x: 22; height: win.headH; spacing: 10
                Text { text: "󰂚"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL; color: win.bar.accentColor; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    font.family: Theme.fontText; text: Tr.t("Notifications"); color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText
                    font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter
                }
                Rectangle {
                    visible: lm.count > 0
                    width: Math.max(24, cnt.implicitWidth + 14); height: 21; radius: 10.5
                    anchors.verticalCenter: parent.verticalCenter
                    color: win.bar.alphaColor(win.bar.accentColor, 0.38)
                    Text { font.family: Theme.fontText; id: cnt; anchors.centerIn: parent; text: win.items.length; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
                }
            }

            Row {
                anchors.right: parent.right; anchors.rightMargin: 20
                y: (win.headH - height) / 2
                spacing: 6
                PillButton {
                    bar: win.bar; lit: Prefs.o.dnd
                    text: !Prefs.o.dnd ? Tr.t("Do not disturb") : Dnd.end !== "" ? Tr.f("Muted until %1", Dnd.end) : Tr.t("Muted")
                    onClicked: Prefs.o.dnd = !Prefs.o.dnd
                }
                PillButton { visible: !Prefs.o.dnd; bar: win.bar; text: Tr.t("for 1 hour"); onClicked: Dnd.hour() }
            }

            ListView {
                id: list
                x: 0; y: win.headH
                width: parent.width
                height: Math.max(0, parent.height - win.headH - win.footH)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: lm
                cacheBuffer: 400
                move: Transition { NumberAnimation { properties: "y"; duration: Theme.ms(280); easing.type: Easing.OutCubic } }
                displaced: Transition { NumberAnimation { properties: "y"; duration: Theme.ms(280); easing.type: Easing.OutCubic } }
                add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.ms(260) } NumberAnimation { property: "x"; from: 70; to: 0; duration: Theme.ms(320); easing.type: Easing.OutCubic } }

                readonly property var host: win
                delegate: NotifCard { win: list.host }
            }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: win.headH + (list.height - height) / 2
                spacing: 8
                opacity: lm.count === 0 ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: Theme.ms(260) } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "󰂛"; font.family: Theme.fontMono; font.pixelSize: 34; color: win.bar.alphaColor(win.bar.accentColor, 0.7) }
                Text { font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; text: Tr.t("No new notifications"); color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText }
            }

            Rectangle {
                x: 16; y: parent.height - 52
                width: parent.width - 32; height: 38; radius: 12
                enabled: lm.count > 0 && !win.clearing
                opacity: enabled ? 1 : 0.4
                color: clearMa.containsMouse && enabled ? Theme.c("#3CFF5D6C") : Theme.c("#14FFFFFF")
                border.width: 1
                border.color: clearMa.containsMouse && enabled ? Theme.c("#B0FF5D6C") : Theme.c("#1EFFFFFF")
                scale: clearMa.pressed ? 0.98 : 1
                Behavior on color { ColorAnimation { duration: Theme.ms(130) } }
                Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }
                Row {
                    anchors.centerIn: parent; spacing: 9
                    Text { text: "󰩹"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: Theme.c("#FF9AA4"); anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        font.family: Theme.fontText; text: Tr.t("Clear all"); color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText
                        font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea { id: clearMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.clearAll() }
            }
        }
    }
}
