import QtQuick
import qs.components
import qs.core

// One background app in the tray. Hover opens its menu, left click brings up its window,
// middle click is whatever the app makes of it, and the wheel goes to the app as well.
Item {
    id: ti
    required property var modelData
    property var bar
    property int uid: 0                // several apps may share one id (Electron does that), so we number them ourselves
    readonly property string kind: "tray:" + uid
    Component.onCompleted: uid = ++bar.trayUid
    readonly property bool shown: bar.activePopup === kind
    width: 28; height: 28

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: height / 2
        color: ti.shown ? ti.bar.alphaColor(ti.bar.accentColor, 0.24) : (zone.containsMouse ? Theme.c("#18FFFFFF") : "transparent")
        border.width: 1
        border.color: ti.shown ? ti.bar.alphaColor(ti.bar.accentColor, 0.65) : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.ms(130) } }
    }
    Image {
        id: img
        anchors.centerIn: parent
        width: 18; height: 18
        source: ti.modelData.icon
        sourceSize: Qt.size(18, 18)
        asynchronous: !String(source).startsWith("image://icon/")      // as in AppIcon
        visible: status === Image.Ready
    }
    Glyph { anchors.horizontalCenter: parent.horizontalCenter; visible: !img.visible; text: "󰀻"; color: Theme.c("#A0AAB5") }

    MouseArea {
        anchors.fill: zone
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) { ti.modelData.secondaryActivate(); return; }
            if (ti.modelData.onlyMenu) return;       // this one is nothing but a menu, and that's already open
            ti.modelData.activate();
            ti.bar.activePopup = "";
        }
        onWheel: wheel => ti.modelData.scroll(wheel.angleDelta.y, false)
    }
    HoverZone {
        id: zone
        bar: ti.bar
        kind: ti.kind
        anchors.leftMargin: -2
        anchors.rightMargin: -2
        onEntered: ti.bar.trayPending = ti.modelData
    }
}
