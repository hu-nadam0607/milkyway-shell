import QtQuick
import qs.core

// The same history as the notification panel. Contents can be hidden in Settings.
LockCard {
    id: ln
    property var view
    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10
        Row {
            width: parent.width
            spacing: 8
            Text { font.family: Theme.fontText; text: Tr.t("Notifications"); color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.Bold }
            Rectangle {
                visible: ln.view.notifs.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(22, cnt.implicitWidth + 12); height: 20; radius: 10
                color: ln.view.tint(ln.view.accent, 0.4)
                Text {
                    font.family: Theme.fontText; id: cnt; anchors.centerIn: parent; text: ln.view.notifs.length; color: Theme.c("#FFFFFF")
                    font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                }
            }
        }

        ListView {
            width: parent.width
            height: parent.height - y
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds
            model: ln.view.notifs
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: nCol.implicitHeight + 22
                radius: 10
                color: Theme.c("#12FFFFFF")
                border.width: 1
                border.color: Theme.c("#1AFFFFFF")
                Column {
                    id: nCol
                    x: 14; y: 11
                    width: parent.width - 28
                    spacing: 2
                    Item {
                        width: parent.width; height: appT.implicitHeight
                        Text {
                            font.family: Theme.fontText; id: appT; width: parent.width - 80; elide: Text.ElideRight; text: modelData.app
                            textFormat: Text.PlainText; color: ln.view.accent; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                        }
                        Text { font.family: Theme.fontText; anchors.right: parent.right; text: ln.view.ago(modelData.time); color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText }
                    }
                    Text {
                        font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight
                        text: Prefs.o.lockContent ? modelData.summary : Tr.t("Content hidden"); textFormat: Text.PlainText; color: Theme.c("#FFFFFF")
                        font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                    }
                    Text {
                        font.family: Theme.fontText; width: parent.width; visible: text !== ""; wrapMode: Text.Wrap; maximumLineCount: 2
                        elide: Text.ElideRight; text: Prefs.o.lockContent ? modelData.body : ""; textFormat: Text.PlainText; color: Theme.c("#C2D0E0")
                        font.pixelSize: Theme.fsText
                    }
                }
            }
            Text {
                font.family: Theme.fontText
                anchors.centerIn: parent
                visible: ln.view.notifs.length === 0
                text: Tr.t("No new notifications")
                color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText
            }
        }
    }
}
