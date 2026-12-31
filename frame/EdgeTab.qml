import QtQuick
import qs.components
import qs.core

// A small tab on the edge of the screen that gives away where a panel is hiding. The panel grows out of this very shape,
// so while that is on screen the tab steps aside. It fits in the gap beside the windows, so it never covers one.
Item {
    id: et
    property var bar
    property real sx: 0
    property real sy: 0
    property bool onLeft: false          // on the left edge instead of the right one
    property bool onBottom: false        // on the bottom edge, lying down
    property bool shaped: true           // off: only the icon is left, on the bare frame
    property bool taken: false           // the panel has taken over the shape
    property bool on: false              // something to tell even without the pointer
    property bool clickable: false
    default property alias icon: slot.data
    signal clicked()
    readonly property bool hovered: hover.hovered
    readonly property bool lit: on || hovered
    readonly property real tabW: bar.frameW + (shaped ? bar.notifTabOut : 0)
    readonly property real tabH: bar.notifTabH
    opacity: taken ? 0 : 1               // not "visible": the pointer still has to be noticed

    MorphSurface {
        visible: et.shaped
        anchors.fill: parent
        bar: et.bar
        sx: et.sx; sy: et.sy
        edgeLeft: et.onLeft ? et.bar.frameW : -4000
        edgeRight: et.onLeft || et.onBottom ? 8000 : et.width - et.bar.frameW
        edgeBottom: et.onBottom ? et.height - et.bar.frameW : 8000
        box: et.onBottom ? Qt.rect((et.width - et.tabH) / 2, et.height - et.tabW, et.tabH, et.tabW + 300)
                         : Qt.rect(et.onLeft ? -300 : et.width - et.tabW, (et.height - et.tabH) / 2, et.tabW + 300, et.tabH)
        fillet: 7
        corner: 8
        amount: 1
        reach: et.bar.tabReach
        // Kept in the background until there is something to tell
        c1: et.lit ? et.bar.accentColor : Theme.dim(et.bar.accentColor, 2.2)
        c2: et.lit ? et.bar.accent2Color : Theme.dim(et.bar.accent2Color, 2.2)
    }
    Item {
        id: slot
        x: et.onLeft || et.onBottom ? 0 : et.width - et.tabW
        y: et.onBottom ? et.height - et.tabW : 0
        width: et.onBottom ? et.width : et.tabW; height: et.onBottom ? et.tabW : et.height
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: et.clickable; onTapped: et.clicked() }
    }
}
