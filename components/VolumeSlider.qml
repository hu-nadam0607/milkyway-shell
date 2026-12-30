import QtQuick
import qs.core

Item {
    id: root
    property int value: 50
    property int maxValue: 150
    property color accentColor: "#7FC8FF"
    property bool muted: false
    signal moved(int pct)

    implicitHeight: 20
    implicitWidth: 160

    property bool dragging: false
    property int dragValue: value
    readonly property int displayValue: dragging ? dragValue : value
    readonly property real ratio: Math.max(0.0, Math.min(1.0, displayValue / Math.max(1, maxValue)))

    function pctFromX(px) {
        var r = Math.max(0.0, Math.min(1.0, px / Math.max(1, track.width)));
        return Math.round(r * maxValue);
    }

    Timer {
        id: sendTimer
        interval: 90
        repeat: false
        onTriggered: root.moved(root.dragValue)
    }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        height: 6
        radius: 3
        color: Theme.c("#22FFFFFF")

        Rectangle {
            width: parent.width * root.ratio
            height: parent.height
            radius: 3
            color: root.muted ? Theme.c("#55FFFFFF") : root.accentColor
            Behavior on color { ColorAnimation { duration: Theme.ms(120) } }
        }
    }

    Rectangle {
        id: knob
        width: 12
        height: 12
        radius: 6
        y: (root.height - height) / 2
        x: Math.max(0, Math.min(root.width - width, root.ratio * root.width - width / 2))
        color: root.muted ? "#9BA3AF" : "#FFFFFF"
        border.width: 1.5
        border.color: root.muted ? Theme.c("#55FFFFFF") : root.accentColor
        scale: sliderMouse.pressed ? 1.18 : (sliderMouse.containsMouse ? 1.08 : 1.0)
        Behavior on scale { NumberAnimation { duration: Theme.ms(100) } }
    }

    MouseArea {
        id: sliderMouse
        anchors.fill: parent
        anchors.margins: -3
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function(mouse) {
            root.dragging = true;
            root.dragValue = root.pctFromX(mouse.x - 3);
            sendTimer.restart();
        }
        onPositionChanged: function(mouse) {
            if (!pressed) return;
            root.dragValue = root.pctFromX(mouse.x - 3);
            if (!sendTimer.running) sendTimer.start();
        }
        onReleased: function(mouse) {
            sendTimer.stop();
            var finalPct = root.pctFromX(mouse.x - 3);
            root.dragValue = finalPct;
            root.dragging = false;
            root.moved(finalPct);
        }
        onCanceled: {
            sendTimer.stop();
            root.dragging = false;
        }
    }
}
