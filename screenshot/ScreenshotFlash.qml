import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core

PanelWindow {
    id: root

    property bool active: false
    property real flashOpacity: 0.0
    property real borderScale: 1.0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: root.active
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    function trigger() {
        anim.stop();
        root.flashOpacity = 0.45;
        root.borderScale = 1.04;
        root.active = true;
        anim.restart();
    }

    ParallelAnimation {
        id: anim
        NumberAnimation {
            target: root
            property: "flashOpacity"
            from: 0.45
            to: 0.0
            duration: Theme.ms(380)
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "borderScale"
            from: 1.04
            to: 1.0
            duration: Theme.ms(320)
            easing.type: Easing.OutQuart
        }
        onFinished: {
            root.active = false;
        }
    }

    // Soft white and cyan flash
    Rectangle {
        anchors.fill: parent
        color: "#D8F0FF"
        opacity: root.flashOpacity
    }

    // Cyan border closing in
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: Theme.accentBright
        border.width: 4
        scale: root.borderScale
        opacity: Math.min(1.0, root.flashOpacity * 2.8)
    }
}
