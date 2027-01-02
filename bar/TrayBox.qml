import QtQuick
import Quickshell.Services.SystemTray
import qs.components
import qs.core

// Collapsed tray: a single symbol at rest, with the icons of background apps sliding out from under it on hover.
// When a new app arrives, the symbol takes on the shell's colour and makes one full turn.
Item {
    id: tb
    property var bar
    readonly property var items: SystemTray.items.values
    readonly property int count: items.length + (bar.updatesShown ? 1 : 0)
    readonly property bool attention: items.some(i => i.status === Status.NeedsAttention)
    readonly property bool updatable: bar.updatesShown && bar.updates.total > 0
    readonly property bool menuOpen: bar.activePopup.startsWith("tray:") || bar.activePopup === "updates"
    readonly property bool wanted: hover.hovered || menuOpen || !Prefs.o.trayCollapse
    property bool open: false
    readonly property real p: Math.max(0, m.value)
    readonly property real pad: (bar.barH - height) / 2      // listen over the full height of the bar
    visible: count > 0
    readonly property real full: icons.implicitWidth + 4
    readonly property real stretched: p * full
    width: 28 + stretched
    height: 28

    onWantedChanged: { openT.stop(); closeT.stop(); if (wanted) openT.restart(); else closeT.restart(); }
    // Apps that were already here when the shell started aren't new, nor is one that only renews its icon
    property var lastSeen: ({})
    property real turn: 0
    property bool greeting: false
    function arrived(appId) {
        if (!settling.running && Date.now() - (lastSeen[appId] || 0) > 3000) hello.restart();
    }
    Connections { target: tb.bar.updates; function onFresh() { hello.restart(); } }
    Timer { id: settling; interval: 6000; running: true }
    SequentialAnimation {
        id: hello
        PropertyAction { target: tb; property: "greeting"; value: true }
        PauseAnimation { duration: Theme.ms(160) }
        NumberAnimation { target: tb; property: "turn"; from: 0; to: 360; duration: Theme.ms(950 * Prefs.timeK); easing.type: Easing.InOutCubic }
        onStopped: { tb.turn = 0; tb.greeting = false; }
    }

    Timer { id: openT; interval: 60; onTriggered: tb.open = true }
    Timer { id: closeT; interval: 420; onTriggered: tb.open = false }
    Morph { id: m; to: tb.open ? 1 : 0; response: to > 0 ? 0.42 : 0.34; damping: to > 0 ? 0.86 : 1.0 }
    HoverHandler { id: hover; margin: tb.pad }

    // The icons stay put and only the gap in front of them opens, so their menus always land right below them
    Item {
        y: -tb.pad
        width: Math.max(0, tb.width - 28); height: tb.bar.barH
        clip: true
        visible: tb.p > 0.01
        Row {
            id: icons
            readonly property var owner: tb.bar
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            opacity: Math.min(1, tb.p * 1.2)
            // In colour when there is something to update
            BarIcon { visible: tb.bar.updatesShown; bar: icons.owner; kind: "updates"; icon: "󰚰"; lit: tb.updatable }
            Repeater {
                model: SystemTray.items
                TrayIcon { property string appId: modelData.id; bar: icons.owner }
                onItemAdded: (i, item) => tb.arrived(item.appId)
                onItemRemoved: (i, item) => tb.lastSeen[item.appId] = Date.now()
            }
        }
    }

    Item {
        anchors.right: parent.right
        width: 28; height: 28
        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: height / 2; color: Theme.c("#18FFFFFF"); opacity: Math.min(1, tb.p) }
        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "󰀘"
            color: tb.greeting ? tb.bar.accentColor : tb.attention ? tb.bar.accent2Color : (tb.open ? tb.bar.accentColor : Theme.c("#A0AAB5"))
            turn: tb.p * 180 + tb.turn
            Behavior on color { ColorAnimation { duration: Theme.ms(260) } }
        }
        // Closed, a dot tells that an app wants something or that there are updates
        Rectangle { visible: (tb.attention || tb.updatable) && !tb.open; x: 20; y: 4; width: 6; height: 6; radius: 3; color: tb.attention ? tb.bar.accent2Color : tb.bar.accentColor }
    }
}
