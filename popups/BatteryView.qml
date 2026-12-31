import QtQuick
import qs.components
import qs.core

// Charge, time left and consumption, and the power modes
Column {
    id: bv
    property var bar
    spacing: 12

    Item {
        width: parent.width; height: 40
        Text { id: ic; anchors.verticalCenter: parent.verticalCenter; text: Battery.icon; font.family: Theme.fontMono; font.pixelSize: 28; color: Theme.batteryColor(Battery.pct) }
        Column {
            anchors.left: ic.right; anchors.leftMargin: 12; anchors.right: big.left; anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            Text { font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight; text: Battery.status; color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText; font.weight: Font.Medium }
            Text {
                font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight; visible: text !== ""; color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText
                readonly property real watts: Battery.there ? Math.abs(Battery.dev.changeRate) : 0
                text: [watts >= 0.1 ? watts.toFixed(1).replace(".", Tr.comma) + " W" : "",
                       Battery.there && Battery.dev.healthSupported ? Tr.f("health %1%", Math.round(Battery.dev.healthPercentage)) : ""].filter(x => x).join("  •  ")
            }
        }
        Text { id: big; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; font.family: Theme.fontText; text: Battery.pct + "%"; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsDisplay; font.weight: Font.Bold }
    }
    Rectangle {
        width: parent.width; height: 6; radius: 3; color: Theme.c("#22FFFFFF")
        Rectangle { width: parent.width * Battery.pct / 100; height: 6; radius: 3; color: Theme.batteryColor(Battery.pct) }
    }
    PowerModes { visible: Power.able; width: parent.width; bar: bv.bar }
    Text { visible: Power.able; font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight; text: Power.slowed || Power.about(Power.mode); color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText }
}
