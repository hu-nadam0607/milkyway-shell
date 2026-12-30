import QtQuick
import qs.core

// Keyboard hints
Row {
    spacing: 22
    Repeater {
        model: [["← →", Tr.t("lapozás")], ["Enter", Tr.t("beállítás")], ["Tab", Tr.t("szűrő")], ["Ctrl+R", Tr.t("véletlen")], ["Esc", Tr.t("bezárás")]]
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
