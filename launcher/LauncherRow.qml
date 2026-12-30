import QtQuick
import Quickshell
import qs.core

// An app, or one of the > commands
Rectangle {
    id: row
    property int index: -1
    property var launcher
    property var list
    readonly property var item: row.launcher.filteredApps[row.index] || null
    visible: row.item !== null
    height: row.item?.isCommand ? 44 : 36
    radius: 10
    color: "transparent"

    Row {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 12
        spacing: 10

        Item {
            width: 22
            height: 22
            anchors.verticalCenter: parent.verticalCenter

            Text {
                anchors.centerIn: parent
                text: row.item?.glyph || "󰒓"
                font.family: Theme.fontMono
                color: row.launcher.accent
                font.pixelSize: Theme.fsIcon
                visible: Boolean(row.item?.isCommand)
            }

            Image {
                id: appIcon
                anchors.fill: parent
                source: (!row.item?.isCommand && row.item?.icon) ? Quickshell.iconPath(row.item?.icon, true) : ""
                sourceSize: Qt.size(22, 22)
                asynchronous: true
                cache: true
                fillMode: Image.PreserveAspectFit
                visible: !row.item?.isCommand && status === Image.Ready
            }

            Text {
                anchors.centerIn: parent
                text: "󰀻"
                font.family: Theme.fontMono
                color: Theme.textMuted
                font.pixelSize: Theme.fsIcon
                visible: !row.item?.isCommand && (appIcon.status === Image.Null || appIcon.status === Image.Error)
            }
        }

        Column {
            width: parent.width - 42
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                font.family: Theme.fontText
                text: row.item?.name || Tr.t("Ismeretlen")
                color: row.index === row.list.selected ? Theme.c("#FFFFFF") : Theme.c("#D0D8E0")
                Behavior on color { ColorAnimation { duration: Theme.ms(160) } }
                font.pixelSize: Theme.fsText
                font.weight: row.item?.isCommand ? Font.Bold : Font.Medium
                elide: Text.ElideRight
                width: parent.width
            }

            Text {
                font.family: Theme.fontText
                visible: Boolean(row.item?.isCommand && row.item?.desc)
                text: row.item?.desc || ""
                color: Theme.textMuted
                font.pixelSize: Theme.fsText
                elide: Text.ElideRight
                width: parent.width
            }
        }
    }

    MouseArea {
        id: appMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: e => { const p = mapToItem(row.list, e.x, e.y); row.list.pointAt(row.index, p.x, p.y); }
        onClicked: row.launcher.launchItem(row.item)
    }
}
