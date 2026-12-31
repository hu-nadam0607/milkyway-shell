import QtQuick
import qs.connect
import qs.core

// Wired connection, networks in range and VPNs
Column {
    id: wv
    property var bar
    property var sys
    readonly property var info: sys.wifi
    readonly property var networks: info.networks || []
    spacing: 7

    component Note: Text { font.family: Theme.fontText; color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }

    Rectangle {
        visible: (wv.info.ethernet || "") !== ""
        width: parent.width; height: 34; radius: 9
        color: Theme.c("#1453D19B")
        border.width: 1; border.color: Theme.c("#4453D19B")
        Text { id: plug; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "󰈀"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: Theme.c("#6EE7B7") }
        Text {
            font.family: Theme.fontText; anchors.left: plug.right; anchors.leftMargin: 8; anchors.right: parent.right; anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter; text: Tr.t("Wired: ") + (wv.info.ethernet || ""); color: Theme.c("#D1FAE5")
            font.pixelSize: Theme.fsText; elide: Text.ElideRight
        }
    }

    Note { visible: !wv.info.enabled; text: Tr.t("Wi-Fi is off.") }
    Repeater {
        model: wv.info.enabled ? wv.networks : []
        Rectangle {
            id: net
            required property var modelData
            readonly property bool current: modelData.inUse
            readonly property bool locked: (modelData.security || "") !== "" && modelData.security !== "--"
            width: parent.width; height: 34; radius: 9
            color: current ? wv.bar.alphaColor(wv.bar.accentColor, 0.2) : (ma.containsMouse ? Theme.c("#20FFFFFF") : Theme.c("#10FFFFFF"))
            border.width: current ? 1 : 0
            border.color: wv.bar.alphaColor(wv.bar.accentColor, 0.5)

            Text {
                id: sig; x: 10; anchors.verticalCenter: parent.verticalCenter; text: Theme.wifiIcon(net.modelData.signal); font.family: Theme.fontMono
                font.pixelSize: Theme.fsIcon; color: net.current ? Theme.c("#7FC8FF") : Theme.c("#9FB2C6")
            }
            Text {
                font.family: Theme.fontText; anchors.left: sig.right; anchors.leftMargin: 8; anchors.right: end.left; anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter; text: net.modelData.ssid; textFormat: Text.PlainText
                color: net.current ? Theme.c("#FFFFFF") : Theme.c("#DCE6F2"); font.pixelSize: Theme.fsText
                font.weight: net.current ? Font.DemiBold : Font.Normal; elide: Text.ElideRight
            }
            Row {
                id: end
                anchors.right: parent.right; anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Text { visible: net.locked; anchors.verticalCenter: parent.verticalCenter; text: "󰌾"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: Theme.c("#7F93A9") }
                Text { font.family: Theme.fontText; anchors.verticalCenter: parent.verticalCenter; text: net.modelData.signal + "%"; color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText }
            }
            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const n = net.modelData;
                    if (n.inUse) wv.sys.run(["wifi-disconnect", n.ssid], Tr.t("Disconnecting: ") + n.ssid);
                    else if (!n.saved && net.locked) wv.sys.form = { mode: n.security.includes("802.1X") ? "eap" : "psk", ssid: n.ssid };
                    else wv.sys.run(["wifi-connect", n.ssid], Tr.t("Connecting: ") + n.ssid);
                }
            }
        }
    }
    Note { visible: Boolean(wv.info.enabled) && wv.networks.length === 0; text: Tr.t("No Wi-Fi networks found.") }

    VpnList {
        width: parent.width
        bar: wv.bar
        info: wv.info
        onAction: (args, hint) => wv.sys.run(args, hint)
        onHiddenRequested: wv.sys.form = { mode: "hidden" }
    }
}
