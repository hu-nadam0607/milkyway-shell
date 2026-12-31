import QtQuick
import QtQuick.Effects
import Quickshell
import qs.components
import qs.core
import qs.lock

// One screen of the login screen: the wallpaper in the frame of the shell, and the middle part of the lock screen with the sessions under it.
// Once logged in only the box goes; the frame is where the shell will draw it again.
Item {
    id: view
    required property var info
    required property var auth
    property real outro: 0
    property bool main: true
    property bool trial: false
    readonly property var self: view
    readonly property bool ready: box.status === Loader.Ready && enter.value > 0.9

    // What the parts of the lock screen ask for
    readonly property bool leaving: outro > 0
    readonly property color accent: info.accent
    readonly property color accent2: info.accent2
    readonly property date now: info.now
    readonly property string user: info.user
    readonly property var faces: ["file://" + info.folder + "face"]
    readonly property real midW: Math.min(410, width - 80)
    property var hands: [0, 0, 0]
    property real t: 40
    function tint(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function focusInput() { if (box.item) box.item.focusInput(); }
    Timer {
        interval: 40; repeat: true; triggeredOnStart: true; running: view.main && !view.leaving
        onTriggered: {
            const d = new Date(), s = d.getSeconds() + d.getMilliseconds() / 1000, m = d.getMinutes() + s / 60;
            view.hands = [s / 60, m / 60, (d.getHours() % 12 + m / 60) / 12];
            view.t = (view.t + 0.04) % 7200;
        }
    }

    // --- Wallpaper ---
    GlassPics { id: glass }
    GlassSlot { index: 0; pics: glass; screenW: view.width; screenH: view.height }
    GlassSlot { index: 1; pics: glass; screenW: view.width; screenH: view.height }
    Image { id: wall; anchors.fill: parent; source: Theme.fileUrl(Theme.glassWallpaper); fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
    Rectangle { anchors.fill: parent; color: Theme.veil; opacity: 0.55 * (1 - view.outro) }
    MouseArea { anchors.fill: parent; onClicked: view.focusInput() }

    // --- Frame ---
    readonly property int frameW: 8
    readonly property int barH: 36
    Item {
        id: sheet
        anchors.fill: parent; visible: false; layer.enabled: true
        GlassBackdrop { anchors.fill: parent; pics: glass; screenW: view.width; screenH: view.height }
        Rectangle { anchors.fill: parent; color: Theme.glassColor }
    }
    Item {
        id: hole
        anchors.fill: parent; visible: false; layer.enabled: true
        Rectangle { x: view.frameW; y: view.barH; width: view.width - 2 * view.frameW; height: view.height - view.barH - view.frameW; radius: 14; color: "black" }
    }
    MultiEffect { anchors.fill: parent; source: sheet; maskEnabled: true; maskSource: hole; maskInverted: true; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
    GreeterBar { width: parent.width; view: view.self; full: view.main; opacity: 1 - view.outro }

    // --- Box ---
    Morph { id: enter; to: wall.status !== Image.Loading && view.width > 0 ? 1 : 0; response: 0.62; damping: 0.80 }
    Loader {
        id: box
        readonly property var host: view         // inside, "view" is the property of the parts themselves
        active: view.main
        x: Math.round((view.width - width) / 2)
        y: Math.round((view.height + view.barH - view.frameW - height) / 2)
        scale: view.leaving ? Math.max(0.001, 1 - Math.pow(Math.min(1, view.outro * 1.25), 2.4)) : Math.min(1, (view.height - view.barH - 40) / Math.max(1, height)) * (0.72 + 0.28 * enter.value)
        opacity: Math.max(0, Math.min(1, view.leaving ? (1 - view.outro) * 3 : enter.value * 1.4))
        sourceComponent: Item {
            id: card
            function focusInput() { center.focusInput(); }
            readonly property bool choice: view.info.sessions.length > 1
            width: view.midW + 60
            height: center.implicitHeight + 24 + (choice ? sessions.height + 34 : 0)
            MorphSurface {
                anchors.fill: parent
                anchors.margins: -reach
                box: Qt.rect(reach, reach, card.width, card.height)
                corner: 22
                amount: 1
                sx: box.x + card.x - reach; sy: box.y + card.y - reach
                pics: glass
                screenW: view.width; screenH: view.height
                c1: view.accent
                c2: view.accent2
            }
            LockCenter { id: center; x: 30; y: 12; width: view.midW; view: box.host }
            Rectangle { visible: card.choice; x: 40; width: card.width - 80; height: 1; y: center.y + center.implicitHeight + 14; color: Theme.c("#1AFFFFFF") }
            GreeterSessions { id: sessions; visible: card.choice; anchors.horizontalCenter: parent.horizontalCenter; y: card.height - height - 16; view: box.host }
        }
    }
    Text {
        visible: view.main && view.height > 900
        anchors.horizontalCenter: parent.horizontalCenter
        y: view.height - 40
        text: Tr.t("Logging in as text: Ctrl + Alt + F3")
        font.family: Theme.fontText; font.pixelSize: Theme.fsText; color: Theme.c("#C2D0E0")
        opacity: 0.75 * (1 - view.outro)
    }
}
