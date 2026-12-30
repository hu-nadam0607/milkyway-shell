import QtQuick

// Hover area of a bar icon that opens a panel. Covers the full height of the bar so there is no dead strip.
MouseArea {
    id: zone
    property var bar
    property string kind: ""
    anchors.fill: parent
    anchors.topMargin: -(bar.barH - parent.height) / 2
    anchors.bottomMargin: anchors.topMargin
    anchors.leftMargin: -6
    anchors.rightMargin: -6
    hoverEnabled: true
    acceptedButtons: Qt.NoButton
    onEntered: bar.popups.enter(zone, kind, parent.mapToItem(null, parent.width / 2, 0).x)
    onExited: bar.popups.leave(zone)
}
