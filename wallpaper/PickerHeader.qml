import QtQuick
import qs.core

// Name and colours of the selected wallpaper, search, filters and the random button
Item {
    id: ph
    property var picker
    signal randomClicked()

    Row {
        x: 26; y: 16; height: 30; spacing: 14
        Text { text: "󰸉"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL; color: ph.picker.c1; anchors.verticalCenter: parent.verticalCenter }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Text {
                font.family: Theme.fontText; text: ph.picker.item ? ph.picker.item.name : Tr.t("No results"); color: Theme.c("#FFFFFF")
                font.pixelSize: Theme.fsText; font.weight: Font.DemiBold; elide: Text.ElideMiddle; width: Math.min(implicitWidth, 460)
            }
            Text {
                font.family: Theme.fontText
                text: (ph.picker.count > 0 ? (ph.picker.selected + 1) + " / " + ph.picker.count : "0 / " + ph.picker.all.length)
                    + (ph.picker.item && ph.picker.item.video ? Tr.t("  •  live wallpaper") : "")
                    + (ph.picker.item && ph.picker.item.path === ph.picker.active ? Tr.t("  •  currently in use") : "")
                color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText
            }
        }
        Row {
            spacing: -5
            anchors.verticalCenter: parent.verticalCenter
            visible: ph.picker.item !== null
            Repeater {
                model: [ph.picker.c1, ph.picker.c2]
                delegate: Rectangle { required property color modelData; width: 18; height: 18; radius: 9; color: modelData; border.width: 2; border.color: Theme.c("#CC0A0D16") }
            }
        }
    }

    Row {
        anchors.right: parent.right; anchors.rightMargin: 24
        y: 16; height: 30; spacing: 8

        Rectangle {
            width: 200; height: 30; radius: 15
            color: Theme.c("#14FFFFFF"); border.width: 1
            border.color: ph.picker.query !== "" ? ph.picker.c1 : Theme.c("#22FFFFFF")
            Row {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                Text { text: "󰍉"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: Theme.c("#9FB2C6"); anchors.verticalCenter: parent.verticalCenter }
                Text {
                    font.family: Theme.fontText
                    width: parent.width - 24; elide: Text.ElideLeft
                    text: ph.picker.query !== "" ? ph.picker.query : Tr.t("Type to search")
                    color: ph.picker.query !== "" ? Theme.c("#FFFFFF") : Theme.c("#7F92A8"); font.pixelSize: Theme.fsText
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
        Repeater {
            model: [["all", Tr.t("All")], ["image", Tr.t("Images")], ["video", Tr.t("Live")]]
            delegate: Rectangle {
                id: pill
                required property var modelData
                readonly property bool on: ph.picker.filter === modelData[0]
                width: pillText.implicitWidth + 26; height: 30; radius: 15
                color: on ? ph.picker.alpha(ph.picker.c1, 0.30) : (pillMa.containsMouse ? Theme.c("#20FFFFFF") : Theme.c("#10FFFFFF"))
                border.width: 1; border.color: on ? ph.picker.alpha(ph.picker.c1, 0.8) : Theme.c("#1CFFFFFF")
                Text {
                    font.family: Theme.fontText; id: pillText; anchors.centerIn: parent; text: pill.modelData[1]
                    color: pill.on ? Theme.c("#FFFFFF") : Theme.c("#B4C3D4"); font.pixelSize: Theme.fsText; font.weight: Font.Medium
                }
                MouseArea { id: pillMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ph.picker.setFilter(pill.modelData[0]) }
            }
        }
        Rectangle {
            width: rndRow.implicitWidth + 28; height: 30; radius: 15
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: ph.picker.alpha(ph.picker.c1, rndMa.containsMouse ? 0.75 : 0.45) }
                GradientStop { position: 1; color: ph.picker.alpha(ph.picker.c2, rndMa.containsMouse ? 0.75 : 0.45) }
            }
            Row {
                id: rndRow
                anchors.centerIn: parent; spacing: 7
                Text { text: "󰒝"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: Theme.c("#FFFFFF"); anchors.verticalCenter: parent.verticalCenter }
                Text {
                    font.family: Theme.fontText; text: Tr.t("Random"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                    color: Theme.c("#FFFFFF"); anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea { id: rndMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ph.randomClicked() }
        }
    }
}
