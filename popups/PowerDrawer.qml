import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.core

PanelWindow {
    id: powerWin

    required property var bar

    screen: powerWin.bar.screen
    anchors {
        top: true
        right: true
    }
    margins {
        top: powerWin.bar.barH - powerWin.bar.dropTopOffset
    }
    implicitWidth: 142
    implicitHeight: 406
    visible: powerWin.bar.powerMenuOpen || powerWin.p > 0
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "milkyway-power"
    WlrLayershell.keyboardFocus: (powerWin.bar.powerMenuOpen && !powerWin.bar.powerByHover) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Fixed input region: takes clicks as soon as it opens, lets everything through once closed
    mask: Region {
        x: powerWin.rightEdge - powerWin.targetW
        y: powerWin.topY
        width: powerWin.bar.powerMenuOpen ? powerWin.targetW + powerWin.bar.frameW : 0
        height: powerWin.bar.powerMenuOpen ? powerWin.targetH : 0
    }

    readonly property bool hovered: drawerHover.hovered
    HoverHandler { id: drawerHover }

    readonly property real openProg: openM.value
    Morph { id: openM; to: powerWin.bar.powerMenuOpen ? 1.0 : 0.0; response: to > 0 ? 0.44 : 0.34; damping: to > 0 ? 0.84 : 1.0 }

    readonly property real p: Math.max(0.0, powerWin.openProg)
    readonly property real targetW: joined ? 90 : 84
    readonly property real targetH: 66 * actions.length + (joined ? 24 : 18)
    readonly property real dw: powerWin.bar.innerR + (powerWin.targetW - powerWin.bar.innerR) * powerWin.p
    readonly property real dh: powerWin.targetH * powerWin.p
    readonly property real srBot: powerWin.bar.innerR
    readonly property real srTop: Math.min(18, powerWin.dw * 0.45, powerWin.dh * 0.45)
    readonly property real br: Math.max(0, Math.min(18, powerWin.dw - powerWin.bar.innerR, powerWin.dh * 0.45))
    readonly property real rightEdge: powerWin.width - powerWin.bar.frameW
    readonly property real lx: powerWin.rightEdge - powerWin.dw
    readonly property real topY: powerWin.bar.dropTopOffset

    // Sunk together with the capsule above: the well under the buttons, seen from the middle of that capsule
    readonly property bool joined: powerWin.bar.powerJoined
    readonly property var capsule: powerWin.bar.powerCapsule
    readonly property real gap: 10
    readonly property vector4d well: !joined || p <= 0 ? Qt.vector4d(0, 0, 0, 0)
        : Qt.vector4d(capsule.width / 2 - Math.max(1, dw + 8 - 2 * gap), capsule.width / 2, 14 + (targetH - 5) * p, 12 * Math.min(1, 2 * p))

    // Some computers can't sleep, virtual ones above all
    property bool sleeps: false
    Process {
        running: true
        command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanSuspend"]
        stdout: StdioCollector { onStreamFinished: powerWin.sleeps = text.includes('"yes"') || text.includes('"challenge"') }
    }

    readonly property var actions: [
        {
            label: Tr.t("Keep awake"),
            icon: Awake.icon,
            hoverColor: "#FFB86B",
            awake: true
        },
        {
            label: Tr.t("Sleep"),
            icon: "󰤄",
            hoverColor: "#B79BFF",
            cmd: "systemctl suspend"
        },
        {
            label: Tr.t("Log out"),
            icon: "󰍃",
            hoverColor: "#7FC8FF",
            cmd: "'" + Quickshell.shellPath("bin/milkyway") + "' logout"
        },
        {
            label: Tr.t("Restart"),
            icon: "󰜉",
            hoverColor: "#FFD166",
            cmd: "systemctl reboot"
        },
        {
            label: Tr.t("Shut down"),
            icon: "󰐥",
            hoverColor: "#FF5D6C",
            cmd: "systemctl poweroff"
        }
    ].filter(a => a.cmd !== "systemctl suspend" || powerWin.sleeps)


    onVisibleChanged: if (visible && powerWin.bar.powerMenuOpen) powerEscScope.forceActiveFocus()
    Connections {
        target: powerWin.bar
        function onPowerMenuOpenChanged() {
            if (powerWin.bar.powerMenuOpen) powerEscScope.forceActiveFocus();
        }
    }

    FocusScope {
        id: powerEscScope
        anchors.fill: parent
        focus: powerWin.bar.powerMenuOpen
        Keys.onEscapePressed: function(event) {
            event.accepted = true;
            powerWin.bar.closePowerRequested();
        }
    }



    MorphSurface {
        anchors.fill: parent
        bar: powerWin.bar
        sx: powerWin.bar.scrW - powerWin.width
        sy: powerWin.bar.barH - powerWin.bar.dropTopOffset
        edgeTop: powerWin.topY
        edgeRight: powerWin.rightEdge
        box: Qt.rect(powerWin.lx, -300, powerWin.dw + 300, 300 + powerWin.topY + powerWin.dh)
        fillet: powerWin.srTop
        corner: powerWin.br
        amount: Math.min(1, Math.max(0, (powerWin.dh - 0.5) / 20))
    }

    // From the last row of the bar down; the rest of the shape is drawn by the capsule itself
    InsetShade {
        visible: powerWin.joined && powerWin.p > 0
        x: powerWin.lx - 24
        y: powerWin.topY - 1
        width: powerWin.dw + 24
        height: powerWin.dh + 1
        origin: Qt.point(x - (powerWin.width - powerWin.gap - cap.width / 2), y + powerWin.bar.barH - powerWin.bar.dropTopOffset - powerWin.bar.barH / 2)
        cap: Qt.size(powerWin.capsule.width, powerWin.capsule.height)
        well: powerWin.well
        depth: powerWin.capsule.glass.depth
        rim: powerWin.capsule.glass.rim
        tint: powerWin.bar.accentColor
    }

    Item {
        x: powerWin.lx
        y: powerWin.topY
        width: powerWin.dw
        height: powerWin.dh
        clip: true
        z: 3

        Column {
            anchors.top: parent.top
            anchors.topMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: powerWin.joined ? 11 : 12
            spacing: 6
            opacity: Math.max(0.0, Math.min(1.0, (powerWin.openProg - 0.12) / 0.7))

            Repeater {
                model: powerWin.actions
                delegate: Rectangle {
                    id: btnRect
                    required property var modelData
                    readonly property bool lit: modelData.awake === true && Awake.on

                    width: 60
                    height: 60
                    radius: 16
                    color: btnMouse.containsMouse
                        ? powerWin.bar.alphaColor(Qt.color(btnRect.modelData.hoverColor), 0.22)
                        : lit ? powerWin.bar.alphaColor(powerWin.bar.accentColor, 0.30) : Theme.c("#14FFFFFF")
                    border.width: 1
                    border.color: btnMouse.containsMouse
                        ? powerWin.bar.alphaColor(Qt.color(btnRect.modelData.hoverColor), 0.78)
                        : lit ? powerWin.bar.alphaColor(powerWin.bar.accentColor, 0.8) : Theme.c("#1EFFFFFF")
                    scale: btnMouse.pressed ? 0.96 : 1.0

                    Behavior on color { ColorAnimation { duration: Theme.ms(120) } }
                    Behavior on border.color { ColorAnimation { duration: Theme.ms(120) } }
                    Behavior on scale { NumberAnimation { duration: Theme.ms(80) } }

                    Text {
                        anchors.centerIn: parent
                        text: btnRect.modelData.icon
                        font.family: Theme.fontMono
                        font.pixelSize: 30
                        color: btnMouse.containsMouse ? Theme.c(btnRect.modelData.hoverColor) : Theme.c("#E6F4FF")
                        Behavior on color { ColorAnimation { duration: Theme.ms(120) } }
                    }

                    MouseArea {
                        id: btnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (btnRect.modelData.awake) Awake.toggle();
                            else Quickshell.execDetached(["sh", "-c", btnRect.modelData.cmd]);
                            powerWin.bar.closePowerRequested();
                        }
                    }
                }
            }
        }
    }
}
