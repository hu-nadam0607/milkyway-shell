import QtQuick
import qs.components
import qs.core

// An app, an open window, the result of a sum, or one of the > commands
Rectangle {
    id: row
    property int index: -1
    property var launcher
    property var list
    readonly property var item: row.launcher.filteredApps[row.index] || null
    readonly property bool pinned: row.launcher.isApp(row.item) && Launches.pinned(row.item.id)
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
            width: 30
            height: 30
            anchors.verticalCenter: parent.verticalCenter

            Text {
                anchors.centerIn: parent
                text: row.item?.glyph || "󰒓"
                font.family: Theme.fontMono
                color: row.launcher.accent
                font.pixelSize: Theme.fsIcon
                visible: Boolean(row.item?.isCommand || row.item?.isSum)
            }

            AppIcon {
                anchors.fill: parent
                visible: !row.item?.isCommand && !row.item?.isSum
                accent: row.launcher.accent
                name: row.item?.icon || ""
                source: visible ? AppIcons.of(row.item?.icon || "") : ""
            }
        }

        Column {
            width: parent.width - 40 - (tag.visible ? tag.width + 10 : 0)
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                font.family: Theme.fontText
                text: row.item?.name || Tr.t("Unknown")
                textFormat: Text.PlainText
                color: row.index === row.list.selected ? Theme.c("#FFFFFF") : Theme.c("#D0D8E0")
                Behavior on color { ColorAnimation { duration: Theme.ms(160) } }
                font.pixelSize: Theme.fsText
                font.weight: row.item?.isCommand || row.item?.isSum ? Font.Bold : Font.Medium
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

    // Where the window is, or what Enter does with the result
    Text {
        id: tag
        visible: text !== ""
        anchors.right: parent.right; anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        font.family: row.pinned ? Theme.fontMono : Theme.fontText
        text: row.pinned ? "󰐃" : row.item?.tag || ""
        color: row.item?.isWindow || row.pinned ? row.launcher.accent : Theme.textMuted
        font.pixelSize: Theme.fsText
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: e => { const p = mapToItem(row.list, e.x, e.y); row.list.pointAt(row.index, p.x, p.y); }
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => { if (e.button === Qt.RightButton) row.launcher.pin(row.item); else row.launcher.launchItem(row.item); }
    }
}
