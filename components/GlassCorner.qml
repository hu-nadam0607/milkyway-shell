import QtQuick
import QtQuick.Effects

// Glass for a frame corner: a rectangle with a circle around (cx, cy) cut out of it.
Item {
    id: corner

    property alias pics: backdrop.pics
    property alias sx: backdrop.sx
    property alias sy: backdrop.sy
    property alias screenW: backdrop.screenW
    property alias screenH: backdrop.screenH
    property real cx: 0
    property real cy: 0
    property real r: 14
    property real topInset: 0

    Item {
        id: content
        anchors.fill: parent
        opacity: 0.0
        layer.enabled: true
        GlassBackdrop { id: backdrop; anchors.fill: parent }
    }

    Item {
        id: maskItem
        anchors.fill: parent
        opacity: 0.0
        layer.enabled: true
        Canvas {
            anchors.fill: parent
            Component.onCompleted: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                ctx.fillStyle = "#FFFFFF";
                ctx.fillRect(0, corner.topInset, width, height - corner.topInset);
                ctx.globalCompositeOperation = "destination-out";
                ctx.beginPath();
                ctx.arc(corner.cx, corner.cy, corner.r, 0, 2 * Math.PI, false);
                ctx.fill();
                ctx.globalCompositeOperation = "source-over";
            }
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: content
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: maskItem
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        visible: backdrop.ready
    }
}
