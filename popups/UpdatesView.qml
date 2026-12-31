import QtQuick
import Quickshell
import qs.components
import qs.core

// What could be updated, one card per package manager, with the command that does it
Column {
    id: uv
    property var bar
    readonly property var up: bar.updates
    property string unfolded: ""
    property string copied: ""
    readonly property int few: 5
    spacing: 10
    onVisibleChanged: if (!visible) unfolded = ""
    Timer { id: copiedT; interval: 1600; onTriggered: uv.copied = "" }

    Repeater {
        model: uv.up ? uv.up.sources : []
        Rectangle {
            id: card
            required property var modelData
            readonly property var items: modelData.items
            readonly property bool some: items.length > 0
            readonly property bool wide: uv.unfolded === modelData.id
            width: uv.width; height: list.implicitHeight + 20; radius: 12
            color: some ? uv.bar.alphaColor(uv.bar.accentColor, 0.13) : Theme.c("#10FFFFFF")
            border.width: 1
            border.color: some ? uv.bar.alphaColor(uv.bar.accentColor, 0.45) : Theme.c("#14FFFFFF")

            Column {
                id: list
                x: 12; y: 10
                width: parent.width - 24
                spacing: 5
                Item {
                    width: parent.width; height: 22
                    Text {
                        font.family: Theme.fontText; anchors.verticalCenter: parent.verticalCenter; text: card.modelData.name
                        color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                    }
                    Text {
                        font.family: Theme.fontText
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        text: card.some ? Tr.f("%1 updates", card.items.length) : (card.modelData.error !== "" ? "" : Tr.t("Up to date"))
                        color: card.some ? uv.bar.accentColor : Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText; font.weight: card.some ? Font.DemiBold : Font.Normal
                    }
                }
                Text {
                    font.family: Theme.fontText; visible: text !== ""; width: parent.width; wrapMode: Text.WordWrap; text: card.modelData.error
                    color: Theme.c("#FFD166"); font.pixelSize: Theme.fsText
                }
                Repeater {
                    model: card.wide ? card.items : card.items.slice(0, uv.few)
                    Item {
                        id: line
                        required property var modelData
                        width: list.width; height: 18
                        Text {
                            font.family: Theme.fontText; anchors.left: parent.left; anchors.right: ver.left; anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter; text: line.modelData[0]; textFormat: Text.PlainText; elide: Text.ElideRight
                            color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText
                        }
                        Text {
                            id: ver; font.family: Theme.fontText; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, parent.width * 0.6)
                            text: line.modelData[1] !== "" ? line.modelData[1] + " → " + line.modelData[2] : line.modelData[2]
                            textFormat: Text.PlainText; elide: Text.ElideMiddle; color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText
                        }
                    }
                }
                Item {
                    visible: card.some
                    width: parent.width; height: 28
                    // A click copies the command, running it is up to the user
                    PillButton {
                        anchors.left: parent.left; anchors.bottom: parent.bottom
                        height: 24; bar: uv.bar
                        text: uv.copied === card.modelData.id ? Tr.t("Copied to the clipboard") : "󰆏  " + card.modelData.cmd
                        onClicked: { Quickshell.execDetached(["wl-copy", "--", card.modelData.cmd]); uv.copied = card.modelData.id; copiedT.restart(); }
                    }
                    PillButton {
                        visible: card.items.length > uv.few
                        anchors.right: parent.right; anchors.bottom: parent.bottom
                        height: 24; bar: uv.bar
                        text: card.wide ? Tr.t("Less") : Tr.f("%1 more", card.items.length - uv.few)
                        onClicked: uv.unfolded = card.wide ? "" : card.modelData.id
                    }
                }
            }
        }
    }
    Text {
        font.family: Theme.fontText
        width: parent.width; horizontalAlignment: Text.AlignHCenter
        text: !uv.up || uv.up.checkedAt === 0 ? "" : Tr.f("Checked: %1", When.time(new Date(uv.up.checkedAt)))
        visible: text !== ""
        color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText
    }
}
