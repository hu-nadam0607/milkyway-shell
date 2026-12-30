import QtQuick
import qs.components
import qs.core

// A small tab on the right edge that gives away where a panel is hiding. The panel grows out of this very shape,
// so while that is on screen the tab steps aside. It fits in the gap beside the windows, so it never covers one.
Item {
    id: et
    property var bar
    property real sx: 0
    property real sy: 0
    property bool taken: false           // the panel has taken over the shape
    property bool on: false              // something to tell even without the pointer
    property bool clickable: false
    default property alias icon: slot.data
    signal clicked()
    readonly property bool hovered: hover.hovered
    readonly property bool lit: on || hovered
    readonly property real tabW: bar.frameW + bar.notifTabOut
    readonly property real tabH: bar.notifTabH
    opacity: taken ? 0 : 1               // not "visible": the pointer still has to be noticed

    MorphSurface {
        anchors.fill: parent
        bar: et.bar
        sx: et.sx; sy: et.sy
        edgeRight: et.width - et.bar.frameW
        box: Qt.rect(et.width - et.tabW, (et.height - et.tabH) / 2, et.tabW + 300, et.tabH)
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
        x: et.width - et.tabW
        width: et.tabW; height: parent.height
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: et.clickable; onTapped: et.clicked() }
    }
}
