import QtQuick
import qs.components
import qs.core

// The pill behind a group of bar items (its look is in CapsuleGlass).
// Put the items inside; with "shown" off they keep working, just without the pill.
Item {
    id: cap
    property var bar
    property bool shown: true
    property bool hot: false         // lit up by something lying on top of it
    property real pad: 6
    default property alias content: slot.data
    property real stretched: 0       // how much wider than at rest it is right now
    property vector4d well: Qt.vector4d(0, 0, 0, 0)      // a drawer it runs on into
    readonly property alias glass: glass
    readonly property bool on: shown && Prefs.capAny
    property real inset: on ? pad : 0

    width: slot.childrenRect.width + 2 * inset
    height: 28
    Behavior on inset { NumberAnimation { duration: Theme.ms(260); easing.type: Easing.OutCubic } }

    CapsuleGlass {
        id: glass
        well: cap.well
        anchors.fill: parent
        bar: cap.bar
        rest: width - cap.stretched
        hot: hover.hovered || cap.hot
        opacity: cap.on ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.ms(260) } }
    }
    HoverHandler { id: hover }
    Item { id: slot; x: cap.inset; width: childrenRect.width; height: parent.height }
}
