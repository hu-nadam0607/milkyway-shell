import QtQuick
import QtQuick.Shapes

// One thing drawn on a picture, in the pixels of that picture: an arrow, a box, a highlight or a cover
Item {
    id: mk
    property string kind: "box"
    property real x1: 0
    property real y1: 0
    property real x2: 0
    property real y2: 0
    property color ink: "#FF4D5E"
    property real thick: 4
    readonly property real lx: Math.min(x1, x2)
    readonly property real ty: Math.min(y1, y2)
    readonly property real wide: Math.abs(x2 - x1)
    readonly property real high: Math.abs(y2 - y1)

    // A cover has sharp edges on whole pixels and nothing shines through it, so what is under it is really gone
    Rectangle {
        visible: mk.kind !== "arrow"
        readonly property bool cover: mk.kind === "cover"
        x: cover ? Math.floor(mk.lx) : mk.lx
        y: cover ? Math.floor(mk.ty) : mk.ty
        width: cover ? Math.ceil(mk.lx + mk.wide) - x : mk.wide
        height: cover ? Math.ceil(mk.ty + mk.high) - y : mk.high
        antialiasing: !cover
        radius: cover ? 0 : mk.kind === "box" ? mk.thick * 1.2 : mk.thick * 0.6
        color: cover ? Qt.rgba(mk.ink.r, mk.ink.g, mk.ink.b, 1) : mk.kind === "box" ? "transparent" : Qt.rgba(mk.ink.r, mk.ink.g, mk.ink.b, 0.36)
        border.width: mk.kind === "box" ? mk.thick : 0
        border.color: mk.ink
    }
    Loader {
        active: mk.kind === "arrow"
        sourceComponent: Shape {
            id: arrow
            preferredRendererType: Shape.CurveRenderer
            readonly property real len: Math.max(1, Math.hypot(mk.x2 - mk.x1, mk.y2 - mk.y1))
            readonly property real ux: (mk.x2 - mk.x1) / len
            readonly property real uy: (mk.y2 - mk.y1) / len
            readonly property real head: Math.min(mk.thick * 5, len * 0.6)
            // a: along the arrow, b: to the side of it
            function at(a, b) { return Qt.point(mk.x1 + ux * a - uy * b, mk.y1 + uy * a + ux * b); }
            ShapePath {
                fillColor: mk.ink
                strokeColor: mk.ink
                strokeWidth: mk.thick * 0.5
                joinStyle: ShapePath.RoundJoin
                PathPolyline {
                    path: {
                        const t = mk.thick * 0.36, n = arrow.len - arrow.head, w = arrow.head * 0.42;
                        return [arrow.at(0, -t * 0.5), arrow.at(n, -t), arrow.at(n - arrow.head * 0.12, -w), arrow.at(arrow.len, 0), arrow.at(n - arrow.head * 0.12, w), arrow.at(n, t), arrow.at(0, t * 0.5), arrow.at(0, -t * 0.5)];
                    }
                }
            }
        }
    }
}
