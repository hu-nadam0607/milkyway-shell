import QtQuick
import qs.core

// Menu of a tray app, shown in the drop-down panel
Column {
    id: tm
    property var bar
    property QtObject item: null
    property bool open: false
    signal done()
    spacing: 8

    Row {
        spacing: 10
        width: parent.width
        Image {
            width: 18; height: 18; source: tm.item ? tm.item.icon : ""; sourceSize: Qt.size(18, 18)
            asynchronous: !String(source).startsWith("image://icon/"); anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            font.family: Theme.fontText
            width: parent.width - 28
            text: tm.item ? (tm.item.tooltipTitle || tm.item.title || tm.item.id) : ""
            color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    Rectangle { width: parent.width; height: 1; color: Theme.c("#1AFFFFFF") }
    TrayMenuList {
        width: parent.width
        bar: tm.bar
        menu: tm.open && tm.item && tm.item.hasMenu ? tm.item.menu : null
        onDone: tm.done()
    }
    Text { font.family: Theme.fontText; visible: tm.item !== null && !tm.item.hasMenu; text: Tr.t("Click the icon to open it"); color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }
}
