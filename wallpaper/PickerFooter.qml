import QtQuick
import qs.core

// Keyboard hints
Row {
    spacing: 22
    Repeater {
        model: [["← →", Tr.t("browse")], ["Enter", Tr.t("apply")], ["Tab", Tr.t("filter")], ["Ctrl+R", Tr.t("random")], ["Esc", Tr.t("close")]]
        delegate: Row {
            required property var modelData
            spacing: 7
            Rectangle {
                width: kt.implicitWidth + 12; height: 18; radius: 5; color: Theme.c("#14FFFFFF"); border.width: 1; border.color: Theme.c("#20FFFFFF")
                Text { id: kt; anchors.centerIn: parent; text: parent.parent.modelData[0]; color: Theme.c("#D3DEEA"); font.pixelSize: Theme.fsText; font.family: Theme.fontText }
            }
            Text { font.family: Theme.fontText; text: parent.modelData[1]; color: Theme.c("#8396AB"); font.pixelSize: Theme.fsText; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
