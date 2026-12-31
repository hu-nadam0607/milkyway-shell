import QtQuick
import qs.components
import qs.core

// Switches for the saved VPNs, and adding a hidden network
Column {
    id: vl
    property var bar
    property var info: ({})
    signal action(var args, string hint)
    signal hiddenRequested()
    spacing: 7
    Text { font.family: Theme.fontText; visible: (vl.info.vpns || []).length > 0; text: "VPN"; color: Theme.c("#9AA9BE"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
    Repeater {
        model: vl.info.vpns || []
        Rectangle {
            id: v
            required property var modelData
            width: vl.width; height: 34; radius: 9
            color: modelData.active ? vl.bar.alphaColor(vl.bar.accentColor, 0.2) : (ma.containsMouse ? Theme.c("#20FFFFFF") : Theme.c("#10FFFFFF"))
            Text {
                id: ic; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "󰖂"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon
                color: v.modelData.active ? vl.bar.accentColor : Theme.c("#9FB2C6")
            }
            Text {
                font.family: Theme.fontText; anchors.left: ic.right; anchors.leftMargin: 8; anchors.right: st.left; anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter; text: v.modelData.name; color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText
                elide: Text.ElideRight; textFormat: Text.PlainText
            }
            Text {
                font.family: Theme.fontText; id: st; anchors.right: parent.right; anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter; text: v.modelData.active ? Tr.t("Disconnect") : Tr.t("Connect")
                color: v.modelData.active ? Theme.c("#FF9AA4") : vl.bar.accentColor; font.pixelSize: Theme.fsText
            }
            MouseArea {
                id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: vl.action([v.modelData.active ? "vpn-down" : "vpn-up", v.modelData.uuid], (v.modelData.active ? Tr.t("Disconnecting: ") : Tr.t("Connecting: ")) + v.modelData.name)
            }
        }
    }
    PillButton { visible: Boolean(vl.info.enabled); bar: vl.bar; text: Tr.t("Hidden network…"); onClicked: vl.hiddenRequested() }
}
