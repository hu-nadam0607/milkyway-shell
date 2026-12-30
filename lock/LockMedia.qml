import QtQuick
import Quickshell.Widgets
import qs.core

// What is playing, with controls that work while locked
LockCard {
    id: lm
    property var view
    height: 120
    Row {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 16
        ClippingRectangle {
            width: 92; height: 92; radius: 14
            color: lm.view.tint(lm.view.accent, 0.22)
            Text { anchors.centerIn: parent; text: "󰎆"; font.family: Theme.fontMono; font.pixelSize: 36; color: lm.view.accent }
            Image {
                anchors.fill: parent
                source: lm.view.player ? lm.view.player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
        Column {
            width: parent.width - 108
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Text {
                font.family: Theme.fontText
                width: parent.width; elide: Text.ElideRight
                text: lm.view.player ? (lm.view.player.trackTitle || Tr.t("Ismeretlen szám")) : Tr.t("Nem szól zene")
                textFormat: Text.PlainText
                color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
            }
            Text {
                font.family: Theme.fontText
                width: parent.width; elide: Text.ElideRight
                visible: text !== ""
                text: lm.view.player ? (lm.view.player.trackArtist || "") : ""
                textFormat: Text.PlainText
                color: Theme.c("#A7B9CE"); font.pixelSize: Theme.fsText
            }
            Row {
                visible: lm.view.player !== null
                topPadding: 4
                spacing: 8
                Repeater {
                    model: ["prev", "play", "next"]
                    delegate: Rectangle {
                        required property string modelData
                        width: 34; height: 34; radius: 17
                        color: mma.containsMouse ? Theme.c("#33FFFFFF") : (modelData === "play" ? lm.view.tint(lm.view.accent, 0.35) : Theme.c("#16FFFFFF"))
                        Text {
                            anchors.centerIn: parent
                            text: modelData === "prev" ? "󰒮" : (modelData === "next" ? "󰒭" : (lm.view.player && lm.view.player.isPlaying ? "󰏤" : "󰐊"))
                            font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL; color: Theme.c("#FFFFFF")
                        }
                        MouseArea {
                            id: mma
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (lm.view.player) {
                                    if (modelData === "prev") lm.view.player.previous();
                                    else if (modelData === "next") lm.view.player.next();
                                    else lm.view.player.togglePlaying();
                                }
                                lm.view.focusInput();
                            }
                        }
                    }
                }
            }
        }
    }
}
