import QtQuick
import Quickshell
import Quickshell.Widgets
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
    readonly property real enter: enterM.value * (1 - Math.min(1, outro * 1.25))
    Morph { id: enterM; to: view.intro > 0.60 ? 1 : 0; response: 0.62; damping: 0.80 }

    readonly property alias info: info
    readonly property color accent: info.accent
    readonly property color accent2: info.accent2
    readonly property var player: info.player
    readonly property var notifs: info.notifs
    readonly property date now: info.now
    readonly property string user: Quickshell.env("USER") || ""
    LockData { id: info }

    readonly property real pad: 22
    readonly property real gap: 14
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
        id: wallImg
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

    // Glow around the box
    Rectangle {
        anchors.fill: box
        anchors.margins: -3
        radius: box.radius + 3
        color: "transparent"
        border.width: 6
        border.color: view.tint(view.accent, 0.22)
        scale: box.scale
        opacity: box.opacity
    }
    ClippingRectangle {
        id: box
        width: 2 * view.sideW + view.midW + 2 * view.gap + 2 * view.pad
        height: center.implicitHeight + 2 * view.pad
        x: Math.round((view.width - width) / 2)
        y: Math.round((view.height - height) / 2)
        radius: 28
        color: "transparent"
        border.width: 2
        border.color: view.accent
        // Rises out of the shock wave, collapses into the centre on unlock
        scale: view.leaving ? Math.max(0.001, 1 - Math.pow(Math.min(1, view.outro * 1.25), 2.4)) : 0.72 + 0.28 * view.enter
        rotation: view.leaving ? 10 * Math.pow(view.outro, 3) : 0
        opacity: Math.max(0, Math.min(1, view.leaving ? (1 - view.outro) * 3 : view.enter * 1.4))
        readonly property real away: 1 - Math.min(1.1, enterM.value)

        GlassBackdrop {
            anchors.fill: parent
            pics: glass
            sx: box.x; sy: box.y
            screenW: view.width; screenH: view.height
            tinted: true
        }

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
                    detail: Tr.t("Bluetooth • csatlakozva") + (modelData.pct < 0 ? Tr.t(" • töltöttség nem elérhető") : "")
                    battery: modelData.pct
                }
            }
            LockDevice {
                view: view.self
                visible: info.btList.length === 0
                glyph: info.btOn ? "\u{F00AF}" : "\u{F00B2}"
                glyphColor: Theme.c("#8FA2B8")
                title: "Bluetooth"
                detail: info.btOn ? Tr.t("Nincs csatlakoztatott eszköz") : Tr.t("Kikapcsolva")
            }
            LockNotifs { width: parent.width; height: parent.height - y; view: view.self }
        }
    }
    readonly property var self: view
}
