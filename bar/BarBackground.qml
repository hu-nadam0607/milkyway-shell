import QtQuick
import qs.components

// Glass, tint and the hairline along the bottom edge of the bar
Item {
    id: bg
    property var bar
    property bool flat: true          // island closed: the workspace glow may use the middle
    function repaint() { line.requestPaint(); }

    GlassBackdrop {
        width: parent.width; height: bg.bar.barH
        pics: bg.bar.pics
        screenW: bg.bar.scrW
        screenH: bg.bar.scrH
    }
    Rectangle { width: parent.width; height: bg.bar.barH; color: bg.bar.frameColor }

    Canvas {
        id: line
        width: parent.width; height: 4
        y: bg.bar.barH - height
        Component.onCompleted: requestPaint()
        onPaint: {
            const b = bg.bar, ctx = getContext("2d"), inset = b.frameW + b.innerR, y = height - b.frameBorderHalf;
            ctx.clearRect(0, 0, width, height);
            ctx.strokeStyle = b.frameBorderCss;
            ctx.lineWidth = b.frameBorderW;
            ctx.beginPath();
            ctx.moveTo(inset, y);
            ctx.lineTo(width - inset, y);
            ctx.stroke();

            if (b.wsPulse <= 0.01 || !bg.flat) return;
            const x1 = width / 2 - 190, x2 = width / 2 + 190, glow = ctx.createLinearGradient(x1, 0, x2, 0);
            glow.addColorStop(0, b.cssRgba(b.accentColor, 0));
            glow.addColorStop(0.2, b.cssRgba(b.accentColor, b.wsPulse * 0.92));
            glow.addColorStop(0.8, b.cssRgba(b.accent2Color, b.wsPulse * 0.92));
            glow.addColorStop(1, b.cssRgba(b.accent2Color, 0));
            ctx.beginPath();
            ctx.moveTo(x1, y);
            ctx.lineTo(x2, y);
            ctx.strokeStyle = glow;
            ctx.lineWidth = 2;
            ctx.stroke();
        }
    }
}
