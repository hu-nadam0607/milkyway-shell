import QtQuick
import QtQuick.Window
import Quickshell
import qs.components
import qs.core

// The lock screen: one glass box with weather and music on the left, clock and password in the middle, devices and notifications on the right
Item {
    id: view

    required property var auth
    property string shot: ""         // picture of the desktop for the entrance
    property real outro: 0           // 0..1 once the password was right
    property bool leaving: false
    property real intro: 0           // 0..1 while the entrance plays
    property bool introDone: false
    property bool instant: false     // there at once, without the entrance
    Component.onCompleted: if (instant) { intro = 1; introDone = true; }
    readonly property real enter: enterM.value * (1 - Math.min(1, outro * 1.25))
    Morph { id: enterM; to: view.intro > 0.60 ? 1 : 0; response: 0.62; damping: 0.80 }

    readonly property alias info: info
    readonly property color accent: info.accent
    readonly property color accent2: info.accent2
    readonly property var player: info.player
    readonly property var notifs: info.notifs
    readonly property date now: info.now
    readonly property string user: Quickshell.env("USER") || ""
    LockData { id: info; resting: view.resting }

    // With the screens off Niri asks for a frame a second at most. Then the clock below only looks now and then whether they are on again.
    property bool resting: false
    property int ticks: 0
    property int frames: 0
    Connections { target: view.Window.window; function onFrameSwapped() { view.frames++; } }
    function watch() {
        if (resting) {
            ticks = frames > 0 ? ticks + 1 : 0;
            frames = 0;
            if (ticks >= 3) { resting = false; ticks = 0; }
        } else if (++ticks >= 75) {           // three seconds
            resting = frames <= 5;
            ticks = frames = 0;
        }
    }

    readonly property real pad: 12
    readonly property real gap: 12
    readonly property real sideW: Math.min(390, width * 0.29)
    readonly property real midW: Math.min(410, width * 0.31)

    function tint(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function ago(ms) { return info.ago(ms); }
    function focusInput() { center.focusInput(); }

    // --- Background ---
    GlassPics { id: glass }          // each screen has its own shape
    GlassSlot { index: 0; pics: glass; screenW: view.width; screenH: view.height }
    GlassSlot { index: 1; pics: glass; screenW: view.width; screenH: view.height }
    Rectangle { anchors.fill: parent; color: Theme.glass(1) }
    Image {
        anchors.fill: parent
        source: Theme.fileUrl(Theme.glassWallpaper)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        onStatusChanged: if (status === Image.Error && info.styleWall !== "" && Theme.glassWallpaper !== info.styleWall) Theme.glassWallpaper = info.styleWall
    }
    Rectangle { anchors.fill: parent; color: Theme.veil }
    LockFx {
        id: fx
        anchors.fill: parent
        visible: !view.introDone || view.leaving
        mode: view.leaving ? 1 : 0
        prog: view.leaving ? view.outro : view.intro
        wall: Theme.glassWallpaper
        shot: view.introDone ? "" : view.shot
        accent: view.accent
        accent2: view.accent2
        // The picture of the desktop is deleted as soon as it has been loaded
        onShotLoaded: Quickshell.execDetached(["rm", "-f", view.shot])
    }
    Timer {
        property int n: 0
        interval: 20; repeat: true; running: !view.introDone && !introAnim.running
        onTriggered: if ((fx.wallReady && ++n > 3) || ++n > 60) introAnim.start()
    }
    NumberAnimation { id: introAnim; target: view; property: "intro"; from: 0; to: 1; duration: 1750; onFinished: view.introDone = true }
    MouseArea { anchors.fill: parent; onClicked: center.focusInput() }

    // Everything below moves by this one clock, some 25 times a second
    property real t: 40
    property var hands: [0, 0, 0]
    Timer {
        interval: view.resting ? 250 : 40; repeat: true; triggeredOnStart: true; running: view.introDone && !view.leaving || view.intro === 0
        onTriggered: {
            view.watch();
            const d = new Date(), s = d.getSeconds() + d.getMilliseconds() / 1000, m = d.getMinutes() + s / 60;
            view.hands = [s / 60, m / 60, (d.getHours() % 12 + m / 60) / 12];
            view.t = (view.t + 0.04) % 7200;
        }
    }

    Item {
        id: box
        width: 2 * view.sideW + view.midW + 2 * view.gap + 2 * view.pad
        height: center.implicitHeight + 2 * view.pad
        x: Math.round((view.width - width) / 2)
        y: Math.round((view.height - height) / 2)
        // Rises out of the shock wave, collapses into the centre on unlock
        scale: view.leaving ? Math.max(0.001, 1 - Math.pow(Math.min(1, view.outro * 1.25), 2.4)) : 0.72 + 0.28 * view.enter
        rotation: view.leaving ? 10 * Math.pow(view.outro, 3) : 0
        opacity: Math.max(0, Math.min(1, view.leaving ? (1 - view.outro) * 3 : view.enter * 1.4))
        readonly property real away: 1 - Math.min(1.1, enterM.value)

        // Glass, rim, glow and shadow are the same as on the panels of the shell
        MorphSurface {
            anchors.fill: parent
            anchors.margins: -reach
            box: Qt.rect(reach, reach, parent.width, parent.height)
            corner: 22
            amount: 1
            sx: parent.x - reach; sy: parent.y - reach
            pics: glass
            screenW: view.width; screenH: view.height
            c1: view.accent
            c2: view.accent2
        }

        Item {
            anchors.fill: parent
            clip: view.leaving || Math.abs(box.away) > 0.001        // the cards slide in from outside; at rest nothing sticks out

            Column {
                x: view.pad; y: view.pad
                width: view.sideW; height: center.implicitHeight
                spacing: 8
                transform: Translate { x: -90 * box.away }
                LockWeather { width: parent.width; height: parent.height - media.height - parent.spacing; view: view.self }
                LockMedia { id: media; width: parent.width; view: view.self }
            }
            LockCenter {
                id: center
                x: view.pad + view.sideW + view.gap; y: view.pad
                width: view.midW
                view: view.self
                transform: Translate { y: 46 * box.away }
            }
            Column {
                x: center.x + view.midW + view.gap; y: view.pad
                width: view.sideW; height: center.implicitHeight
                spacing: 8
                transform: Translate { x: 90 * box.away }

                LockDevice {
                    view: view.self
                    visible: Battery.there
                    glyph: Battery.icon; glyphColor: Theme.batteryColor(Battery.pct)
                    title: Tr.t("Battery"); detail: Battery.status
                    battery: Battery.pct
                }
                LockDevice {
                    readonly property var net: info.net
                    view: view.self
                    visible: net.known
                    color: net.online ? Theme.c("#12FFFFFF") : Theme.c("#38FF4D5E")
                    border.color: net.online ? Theme.c("#1AFFFFFF") : Theme.c("#FF6B7A")
                    glyph: net.wifi ? Theme.wifiIcon(net.signal) : (net.wired ? "\u{F0200}" : "\u{F092E}")
                    glyphColor: net.online ? view.accent : Theme.c("#FF8C98")
                    title: net.title
                    detail: net.detail
                }
                Repeater {
                    model: info.btList.slice(0, 3)
                    LockDevice {
                        required property var modelData
                        view: center.view
                        glyph: info.btIcon(modelData.icon)
                        title: modelData.name
                        detail: Tr.t("Bluetooth • connected") + (modelData.pct < 0 ? Tr.t(" • battery level not available") : "")
                        battery: modelData.pct
                    }
                }
                LockDevice {
                    view: view.self
                    visible: info.btList.length === 0
                    glyph: info.btOn ? "\u{F00AF}" : "\u{F00B2}"
                    glyphColor: Theme.c("#8FA2B8")
                    title: "Bluetooth"
                    detail: info.btOn ? Tr.t("No device connected") : Tr.t("Switched off")
                }
                LockNotifs { width: parent.width; height: parent.height - y; view: view.self }
            }
        }
    }
    readonly property var self: view
}
