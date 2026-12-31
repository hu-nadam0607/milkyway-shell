import QtQuick
import qs.components
import qs.core

// Title row of the volume, brightness, battery, Wi-Fi, Bluetooth and USB panels: search, on/off and the way into Settings
Column {
    id: ph
    property var bar
    property var sys
    property string kind: ""
    readonly property bool radio: kind === "bt" || kind === "wifi"
    spacing: 10

    Item {
        width: parent.width; height: 26
        Text {
            font.family: Theme.fontText
            anchors.left: parent.left; anchors.right: buttons.left; anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: ph.kind === "bt" ? "Bluetooth" : (ph.kind === "wifi" ? Tr.t("Wi-Fi & network") : (ph.kind === "usb" ? Tr.t("USB drives") : ph.kind === "updates" ? Tr.t("Updates") : ph.kind === "bright" ? Tr.t("Brightness") : ph.kind === "battery" ? Tr.t("Battery") : Tr.t("Sound & devices")))
            color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
        }
        Row {
            id: buttons
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            PillButton { visible: ph.radio; height: 24; bar: ph.bar; text: ph.sys.scanning ? Tr.t("Searching…") : Tr.t("Search"); onClicked: ph.sys.scan() }
            PillButton {
                visible: ph.kind === "updates"; height: 24; bar: ph.bar
                text: ph.bar.updates && ph.bar.updates.checking ? Tr.t("Searching…") : Tr.t("Check")
                onClicked: ph.bar.updates.check(false)
            }
            Toggle {
                visible: ph.radio
                bar: ph.bar
                on: Boolean(ph.kind === "bt" ? ph.sys.bt.powered : ph.sys.wifi.enabled)
                onToggled: ph.sys.run([ph.kind + "-toggle"])
            }
            PillButton {
                visible: ph.kind !== "usb"
                height: 24; bar: ph.bar; lit: true; text: Tr.t("Settings ↗")
                onClicked: { const page = ph.kind === "bright" ? "screen" : ph.kind === "battery" ? "power" : ph.kind; ph.bar.activePopup = ""; ph.bar.openSettingsTabRequested(page); }
            }
        }
    }
    Rectangle { width: parent.width; height: 1; color: Theme.c("#1AFFFFFF") }
}
