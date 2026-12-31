import QtQuick
import Quickshell.Bluetooth
import qs.core

// Bluetooth in the drop-down panel: pending requests, visibility, devices
Column {
    id: bl
    property var bar
    property var info: ({})
    signal action(var args, string hint)
    spacing: 8

    BtPrompt { id: prompt; width: parent.width; bar: bl.bar }
    function grabFocus() { prompt.grab(); }

    Text {
        font.family: Theme.fontText
        visible: !bl.info.powered
        text: !bl.info.ok && !bl.info.noController ? Tr.t("Loading…") : bl.info.noController ? Tr.t("No Bluetooth adapter.") : Tr.t("Bluetooth is off.")
        color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText
    }

    Rectangle {
        visible: Boolean(bl.info.powered)
        width: parent.width; height: 46; radius: 9
        color: visMa.containsMouse ? Theme.c("#1CFFFFFF") : Theme.c("#10FFFFFF")
        border.width: bl.bar.bt.visibleOn ? 1 : 0
        border.color: bl.bar.alphaColor(bl.bar.accentColor, 0.6)
        Column {
            x: 10; width: parent.width - 66; anchors.verticalCenter: parent.verticalCenter
            Text { font.family: Theme.fontText; text: Tr.t("Visible and receiving"); color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText }
            Text {
                font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight
                text: bl.bar.bt.visibleOn ? Tr.t("Other devices can see this computer now") : Tr.t("Pair or send files from a phone")
                color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText
            }
        }
        Rectangle {
            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
            width: 34; height: 22; radius: 11
            color: bl.bar.bt.visibleOn ? bl.bar.alphaColor(bl.bar.accentColor, 0.45) : Theme.c("#22FFFFFF")
            border.width: 1; border.color: bl.bar.bt.visibleOn ? bl.bar.accentColor : Theme.c("#33FFFFFF")
            Rectangle { width: 16; height: 16; radius: 8; y: 3; x: bl.bar.bt.visibleOn ? 15 : 3; color: "#FFFFFF"; Behavior on x { NumberAnimation { duration: Theme.ms(130) } } }
        }
        MouseArea { id: visMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bl.bar.bt.setVisible(!bl.bar.bt.visibleOn) }
    }

    Repeater {
        model: bl.info.powered ? [[Tr.t("Connected"), "connected"], [Tr.t("Paired"), "paired"], [Tr.t("Devices found"), "available"]] : []
        Column {
            id: sec
            required property var modelData
            readonly property string kind: modelData[1]
            readonly property var list: bl.info[kind] || []
            visible: list.length > 0
            width: bl.width
            spacing: 6
            Text {
                font.family: Theme.fontText; text: sec.modelData[0]; color: sec.kind === "connected" ? bl.bar.accentColor : Theme.c("#9AA9BE")
                font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
            }
            Repeater {
                model: sec.list
                Rectangle {
                    id: row
                    required property var modelData
                    readonly property bool on: sec.kind === "connected"
                    readonly property var dev: on ? (Bluetooth.devices.values.find(d => d.address.toUpperCase() === modelData.mac) || null) : null
                    readonly property int pct: dev && dev.batteryAvailable ? Math.round(dev.battery * 100) : -1
                    width: parent.width; height: 34; radius: 9
                    color: on ? bl.bar.alphaColor(bl.bar.accentColor, ma.containsMouse ? 0.25 : 0.14) : (ma.containsMouse ? Theme.c("#22FFFFFF") : Theme.c("#10FFFFFF"))
                    border.width: on ? 1 : 0
                    border.color: bl.bar.alphaColor(bl.bar.accentColor, 0.45)
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const d = row.modelData;
                            if (row.on) bl.action(["bt-disconnect", d.mac], Tr.t("Disconnected: ") + d.name);
                            else if (sec.kind === "paired") bl.action(["bt-connect", d.mac], Tr.t("Connecting: ") + d.name);
                            else if (!bl.bar.bt.pairing) { bl.bar.bt.pair(d.mac); bl.action([], Tr.t("Pairing: ") + d.name); }
                        }
                    }
                    Text {
                        id: gl; x: 10; width: 20; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
                        text: bl.bar.bt.glyph(row.modelData.icon); font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon
                        color: row.on ? bl.bar.accentColor : Theme.c("#9EB2C8")
                    }
                    Text {
                        font.family: Theme.fontText; anchors.left: gl.right; anchors.leftMargin: 8; anchors.right: end.left; anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; color: Theme.c("#EAF2FB")
                        font.pixelSize: Theme.fsText; elide: Text.ElideRight; textFormat: Text.PlainText
                    }
                    Row {
                        id: end
                        anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Text {
                            visible: row.pct >= 0; text: Theme.batteryIcon(row.pct); font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon
                            color: Theme.batteryColor(row.pct); anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            font.family: Theme.fontText; visible: row.pct >= 0; text: row.pct + "%"; color: Theme.c("#FFFFFF")
                            font.pixelSize: Theme.fsText; anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            font.family: Theme.fontText
                            text: row.on ? (ma.containsMouse ? Tr.t("Disconnect") : Tr.t("Connected")) : (sec.kind === "paired" ? Tr.t("Connect") : Tr.t("Pair"))
                            color: row.on ? (ma.containsMouse ? Theme.c("#FF9AA4") : Theme.c("#7BE0A0")) : bl.bar.accentColor
                            font.pixelSize: Theme.fsText; anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            visible: sec.kind !== "available" && Boolean(row.modelData.canSend)
                            text: "󰒊"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: sMa.containsMouse ? Theme.c("#FFFFFF") : bl.bar.accent2Color; anchors.verticalCenter: parent.verticalCenter
                            MouseArea {
                                id: sMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { bl.bar.bt.sendFile(row.modelData.mac); bl.bar.activePopup = ""; }
                            }
                        }
                    }
                }
            }
        }
    }
    Text {
        font.family: Theme.fontText
        visible: Boolean(bl.info.powered) && ["connected", "paired", "available"].every(k => (bl.info[k] || []).length === 0)
        text: Tr.t("No devices found. Press Search."); color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText
    }
}
