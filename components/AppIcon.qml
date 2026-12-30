import QtQuick
import QtQuick.Shapes
import qs.core

// A program as a planet with its orbit, the same as scripts/backend/icons.py draws for the other programs.
// Without the shell's own icons (Settings) it is just the picture, on a tile if there is one.
Item {
    id: ic
    property string source: ""          // see AppIcons.of
    property string name: ""            // decides where the moon stands
    property string glyph: "󰀻"          // shown without a picture
    property color accent: Theme.accent
    property bool tile: false
    readonly property bool ring: Prefs.o.ownIcons
    readonly property real angle: { let s = 0; for (const c of name) s += c.codePointAt(0); return s * 47 % 360; }
    readonly property real r: width * 29 / 64
    height: width

    Loader {
        anchors.fill: parent
        active: ic.ring
        sourceComponent: Item {
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: RadialGradient {
                        centerX: ic.width * 0.4; centerY: ic.width * 0.33; centerRadius: ic.width * 0.77; focalX: centerX; focalY: centerY
                        GradientStop { position: 0; color: Theme.light ? "#FFFFFF" : "#253246" }
                        GradientStop { position: 0.6; color: Theme.light ? "#F1F5FA" : "#121A28" }
                        GradientStop { position: 1; color: Theme.light ? "#D9E2EE" : "#080D16" }
                    }
                    PathAngleArc { centerX: ic.width / 2; centerY: ic.width / 2; radiusX: ic.r; radiusY: ic.r; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    strokeColor: Qt.alpha(ic.accent, 0.3); strokeWidth: Math.max(1, ic.width * 0.024); fillColor: "transparent"
                    PathAngleArc { centerX: ic.width / 2; centerY: ic.width / 2; radiusX: ic.r; radiusY: ic.r; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    strokeColor: ic.accent; strokeWidth: Math.max(1.4, ic.width * 0.034); fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: ic.width / 2; centerY: ic.width / 2; radiusX: ic.r; radiusY: ic.r; startAngle: ic.angle - 230; sweepAngle: 230 }
                }
            }
            Rectangle {
                width: Math.max(3.4, ic.width * 0.082); height: width; radius: width / 2
                color: Theme.light ? "#17243F" : "#FFFFFF"
                x: ic.width / 2 + ic.r * Math.cos(ic.angle * Math.PI / 180) - width / 2
                y: ic.width / 2 + ic.r * Math.sin(ic.angle * Math.PI / 180) - width / 2
            }
        }
    }
    Rectangle { visible: !ic.ring && ic.tile; anchors.fill: parent; radius: width * 0.3; color: Qt.alpha(ic.accent, 0.22) }
    Image {
        id: pic
        anchors.centerIn: parent
        width: Math.round(ic.width * (ic.ring ? 0.6 : ic.tile ? 0.7 : 0.76)); height: width
        source: ic.source
        sourceSize: Qt.size(width * 2, width * 2)
        asynchronous: !ic.source.startsWith("image://icon/")      // Qt's icon loader does not take two threads at once
        fillMode: Image.PreserveAspectFit
        mipmap: true
        visible: status === Image.Ready
    }
    Text { anchors.centerIn: parent; visible: !pic.visible && pic.status !== Image.Loading; text: ic.glyph; font.family: Theme.fontMono; font.pixelSize: Math.round(ic.width * 0.46); color: ic.accent }
}
