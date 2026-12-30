import QtQuick
import qs.components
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
            width: 30
            height: 30
            anchors.verticalCenter: parent.verticalCenter

            Text {
                anchors.centerIn: parent
                text: row.item?.glyph || "󰒓"
                font.family: Theme.fontMono
                color: row.launcher.accent
                font.pixelSize: Theme.fsIcon
                visible: Boolean(row.item?.isCommand)
            }

            AppIcon {
                anchors.fill: parent
                visible: !row.item?.isCommand
                accent: row.launcher.accent
                name: row.item?.icon || ""
                source: visible ? AppIcons.of(row.item?.icon || "") : ""
            }
        }

        Column {
            width: parent.width - 50
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                font.family: Theme.fontText
                text: row.item?.name || Tr.t("Unknown")
                textFormat: Text.PlainText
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
