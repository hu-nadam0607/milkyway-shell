import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core

// One side of the screen frame: the narrow strip and its two rounded corners in a single window.
// Also watches the spots that open on hover (right edge: notifications, near the bottom: wallpapers on the left, quick switches on the right).
PanelWindow {
    id: side

    required property var bar
    property bool right: false
    readonly property bool rightTabs: right && !bar.plain
    readonly property bool leftTabs: !right && !bar.plain
    readonly property bool quickHovered: rightTabs && Prefs.o.edgeQuick && quick.hovered
    readonly property bool edgeHovered: edgeHover.hovered || (rightTabs && Prefs.o.edgeNotifs && tab.hovered) || (leftTabs && Prefs.o.edgeWallpaper && walls.hovered)
    readonly property real bw: bar.frameBorderW
    readonly property real cw: bar.frameW + bar.innerR
    readonly property real topH: bar.innerR + bw
    function repaint() { topCanvas.requestPaint(); bottomCanvas.requestPaint(); }

    screen: bar.screen
    visible: bar.alive
    anchors { top: true; bottom: true; left: !side.right; right: side.right }
    margins { top: bar.barH - side.bw }
    implicitWidth: side.cw
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "milkyway-corner"   // Niri has no blur rule for this one
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {
        x: side.right ? side.cw - side.bar.frameW : 0
        y: 7
        width: side.bar.frameW
        height: side.height - 7
        Region { x: tab.x + tab.width - tab.tabW; y: tab.y + 8; width: side.rightTabs ? tab.tabW : 0; height: side.rightTabs ? tab.height - 16 : 0 }
        Region { x: quick.x + quick.width - quick.tabW; y: quick.y + 8; width: side.rightTabs ? quick.tabW : 0; height: side.rightTabs ? quick.height - 16 : 0 }
        Region { x: walls.x; y: walls.y + 8; width: side.leftTabs ? walls.tabW : 0; height: side.leftTabs ? walls.height - 16 : 0 }
    }

    Item {
        visible: side.right
        x: side.cw - 3; y: 7
        width: 3; height: quick.y                // below that the quick switches are at home
        HoverHandler { id: edgeHover }
    }

    // --- Strip ---
    Item {
        x: side.right ? side.cw - width : 0
        y: side.topH
        width: side.bar.frameW
        height: side.height - side.topH - side.cw
        GlassBackdrop {
            anchors.fill: parent
            sx: side.right ? side.bar.scrW - width : 0
            sy: side.bar.barH + side.bar.innerR
            pics: side.bar.pics
            screenW: side.bar.scrW
            screenH: side.bar.scrH
        }
        Rectangle {
            anchors.fill: parent
            color: side.bar.frameColor
            Rectangle {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                x: side.right ? 0 : parent.width - width
                width: side.bw
                color: side.bar.frameBorderColor
            }
        }
    }

    // --- Top corner ---
    GlassCorner {
        width: side.cw; height: side.topH
        sx: side.right ? side.bar.scrW - width : 0
        sy: side.bar.barH - side.bw
        pics: side.bar.pics
        screenW: side.bar.scrW
        screenH: side.bar.scrH
        cx: side.right ? 0 : width
        cy: side.topH
        r: side.bar.innerR
        topInset: side.bw
    }
    Canvas {
        id: topCanvas
        width: side.cw; height: side.topH
        Component.onCompleted: requestPaint()
        onPaint: {
            const ctx = getContext("2d"), L = side.bar.frameW, ir = side.bar.innerR, bw = side.bw, half = side.bar.frameBorderHalf;
            ctx.reset();
            if (side.right) { ctx.translate(width, 0); ctx.scale(-1, 1); }
            ctx.beginPath();
            ctx.moveTo(0, bw);
            ctx.lineTo(L + ir, bw);
            if (ir > 0) ctx.arc(L + ir, bw + ir, ir, -Math.PI / 2, Math.PI, true);
            else ctx.lineTo(L, bw);
            ctx.lineTo(0, height);
            ctx.closePath();
            ctx.fillStyle = side.bar.frameFillCss;
            ctx.fill();

            ctx.beginPath();
            ctx.moveTo(L + ir, half);
            if (ir > 0) ctx.arc(L + ir, bw + ir, ir + half, -Math.PI / 2, Math.PI, true);
            else { ctx.lineTo(L - half, half); ctx.lineTo(L - half, height); }
            ctx.strokeStyle = side.bar.frameBorderCss;
            ctx.lineWidth = bw;
            ctx.stroke();
        }
    }

    // --- Bottom corner ---
    GlassCorner {
        y: side.height - height
        width: side.cw; height: side.cw
        sx: side.right ? side.bar.scrW - width : 0
        sy: side.bar.scrH - height
        pics: side.bar.pics
        screenW: side.bar.scrW
        screenH: side.bar.scrH
        cx: side.right ? 0 : width
        cy: 0
        r: side.bar.innerR
        topInset: 0
    }
    Canvas {
        id: bottomCanvas
        y: side.height - height
        width: side.cw; height: side.cw
        Component.onCompleted: requestPaint()
        onPaint: {
            const ctx = getContext("2d"), L = side.bar.frameW, ir = side.bar.innerR, bw = side.bw, half = side.bar.frameBorderHalf;
            ctx.reset();
            if (side.right) { ctx.translate(width, 0); ctx.scale(-1, 1); }
            ctx.beginPath();
            ctx.moveTo(0, 0);
            ctx.lineTo(L, 0);
            if (ir > 0) ctx.arc(L + ir, 0, ir, Math.PI, Math.PI / 2, true);
            else ctx.lineTo(L, 0);
            ctx.lineTo(L + ir, height);
            ctx.lineTo(0, height);
            ctx.closePath();
            ctx.fillStyle = side.bar.frameFillCss;
            ctx.fill();

            ctx.beginPath();
            ctx.moveTo(L - half, 0);
            if (ir > 0) ctx.arc(L + ir, 0, ir + half, Math.PI, Math.PI / 2, true);
            else { ctx.lineTo(L - half, half); ctx.lineTo(L + ir, half); }
            ctx.strokeStyle = side.bar.frameBorderCss;
            ctx.lineWidth = bw;
            ctx.stroke();
        }
    }

    // Sits at the height where the notification panel comes out
    NotifTab {
        id: tab
        visible: side.rightTabs
        bar: side.bar
        width: side.cw; height: 76
        y: side.bw + (side.height - side.bw - height) / 2
        sx: side.bar.scrW - side.cw
        sy: side.bar.barH - side.bw + y
    }
    // Just above the bottom corner, where the quick switches come out
    QuickTab {
        id: quick
        visible: side.rightTabs
        bar: side.bar
        width: side.cw; height: 76
        y: side.height - side.cw - height + 12
        sx: side.bar.scrW - side.cw
        sy: side.bar.barH - side.bw + y
    }
    // The same on the left, for the wallpapers
    WallpaperTab {
        id: walls
        visible: side.leftTabs
        bar: side.bar
        width: side.cw; height: 76
        y: quick.y
        sy: quick.sy
    }
}
