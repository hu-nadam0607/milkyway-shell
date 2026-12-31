import QtQuick
import qs.components
import qs.core

// USB drives: every partition can be mounted and unmounted by itself, or the whole drive made safe to pull out
Column {
    id: uv
    property var bar
    readonly property var usb: bar.usb
    spacing: 12

    Repeater {
        model: uv.usb.drives
        Column {
            id: drive
            required property var modelData
            readonly property bool working: uv.usb.working === modelData.id
            width: uv.width
            spacing: 7

            Item {
                width: parent.width; height: 28
                Text { id: ic; anchors.verticalCenter: parent.verticalCenter; text: "󱊞"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL; color: uv.bar.accentColor }
                Text {
                    font.family: Theme.fontText
                    anchors.left: ic.right; anchors.leftMargin: 9; anchors.right: sz.left; anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: drive.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight
                    color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                }
                Text {
                    font.family: Theme.fontText; id: sz; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    text: drive.modelData.size; color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText
                }
            }

            Text { font.family: Theme.fontText; visible: drive.modelData.parts.length === 0; text: Tr.t("No readable partition on it."); color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }
            Repeater {
                model: drive.modelData.parts
                Rectangle {
                    id: part
                    required property var modelData
                    readonly property bool on: modelData.mount !== ""
                    readonly property bool working: uv.usb.working === modelData.dev
                    width: drive.width; height: 48; radius: 10
                    color: on ? uv.bar.alphaColor(uv.bar.accentColor, ma.containsMouse ? 0.26 : 0.18) : Theme.c("#10FFFFFF")
                    border.width: 1
                    border.color: on ? uv.bar.alphaColor(uv.bar.accentColor, 0.5) : Theme.c("#14FFFFFF")
                    Behavior on color { ColorAnimation { duration: Theme.ms(130) } }

                    // A mounted partition opens in the file manager
                    MouseArea {
                        id: ma; anchors.fill: parent; enabled: part.on; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { uv.usb.open(part.modelData); uv.bar.activePopup = ""; }
                    }
                    Column {
                        x: 12
                        width: parent.width - 24 - (btn.visible ? btn.width + 8 : 0)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text {
                            font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight; text: part.modelData.name
                            textFormat: Text.PlainText; color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                        }
                        Text {
                            font.family: Theme.fontText
                            width: parent.width; elide: Text.ElideRight
                            text: [part.modelData.locked ? Tr.t("encrypted") : part.modelData.fs, part.on && part.modelData.free !== "" ? Tr.f("%1 free", part.modelData.free) : part.modelData.size].filter(x => x).join("  •  ")
                            color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText
                        }
                    }
                    PillButton {
                        id: btn
                        visible: part.modelData.canMount
                        anchors.right: parent.right; anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        bar: uv.bar
                        enabled: uv.usb.working === ""
                        opacity: enabled || part.working ? 1 : 0.45
                        text: part.working ? Tr.t("Working…") : (part.on ? Tr.t("Unmount") : Tr.t("Mount"))
                        onClicked: if (part.on) uv.usb.unmount(part.modelData); else uv.usb.mount(part.modelData)
                    }
                }
            }
            PillButton {
                width: parent.width; height: 32
                bar: uv.bar
                main: true
                enabled: uv.usb.working === ""
                opacity: enabled || drive.working ? 1 : 0.45
                text: drive.working ? Tr.t("Finishing writes, wait…") : Tr.t("Remove safely")
                onClicked: uv.usb.eject(drive.modelData)
            }
        }
    }
}
