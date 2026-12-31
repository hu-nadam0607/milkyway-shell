import QtQuick
import Quickshell
import qs.components
import qs.core

// The bar of the shell, before anybody has logged in: the name, a greeting, and what one may need without a session
Item {
    id: gb
    property var view
    property bool full: true             // the other screens only have the frame
    readonly property var info: view.info
    height: 36

    component Label: Text { anchors.verticalCenter: parent?.verticalCenter; font.family: Theme.fontText; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold; color: Theme.c("#E6F4FF") }
    component Holder: Item {
        default property alias items: line.data
        height: 28; width: line.implicitWidth + 30
        anchors.verticalCenter: parent?.verticalCenter
        Behavior on width { NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }
        CapsuleGlass { anchors.fill: parent; tint: gb.view.accent }
        Row { id: line; anchors.centerIn: parent; height: 28; spacing: 14 }
    }

    Holder {
        x: 12
        visible: gb.full
        GalaxyIcon { width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter; c1: gb.view.accent; c2: gb.view.accent2 }
        Label { text: "milkyway-shell" }
    }
    Holder {
        x: (gb.width - width) / 2
        visible: gb.full
        Label { text: "✦"; color: gb.view.accent }
        Label { text: gb.info.greeting }
    }

    // --- Power: restarting and switching off want a second click ---
    property string asked: ""
    property string note: ""
    Timer { id: forget; interval: 4000; onTriggered: { gb.asked = ""; gb.note = ""; } }
    function press(key) {
        forget.restart();
        if (key !== "suspend" && gb.asked !== key) { gb.asked = key; gb.note = key === "reboot" ? Tr.t("Restart? Click again") : Tr.t("Power off? Click again"); return; }
        gb.asked = "";
        gb.note = gb.view.trial ? Tr.t("Only a trial, nothing happens") : "";
        if (!gb.view.trial) Quickshell.execDetached(["systemctl", key]);
        gb.view.focusInput();
    }
    Holder {
        x: gb.width - width - 12
        visible: gb.full
        Label { visible: text !== ""; text: gb.note; color: gb.view.accent }
        Label {
            visible: text !== ""
            text: gb.info.layoutName; color: gb.view.accent
            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: gb.info.names.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { gb.info.nextLayout(); gb.view.focusInput(); } }
        }
        // Only on a computer that has one; the time left comes out on hover
        Row {
            visible: Battery.there
            anchors.verticalCenter: parent.verticalCenter
            height: 28; spacing: 6
            Label { visible: charge.hovered && gb.note === ""; text: Battery.status; color: gb.view.accent }
            Text { anchors.verticalCenter: parent.verticalCenter; text: Battery.icon; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: Battery.low ? Theme.batteryColor(0) : gb.view.accent }
            Label { text: Battery.pct + "%" }
            HoverHandler { id: charge }
        }
        Text { visible: text !== ""; anchors.verticalCenter: parent.verticalCenter; text: gb.info.netIcon; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: Theme.c("#C9D6E4") }
        Rectangle { width: 1; height: 14; anchors.verticalCenter: parent.verticalCenter; color: Theme.c("#33FFFFFF") }
        Repeater {
            model: [{ k: "suspend", i: "󰤄" }, { k: "reboot", i: "󰜉" }, { k: "poweroff", i: "󰐥" }]
            Text {
                required property var modelData
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.i; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon
                color: gb.asked === modelData.k ? Theme.c("#FF6B7A") : over.containsMouse ? gb.view.accent : Theme.c("#C9D6E4")
                Behavior on color { ColorAnimation { duration: Theme.ms(140) } }
                MouseArea { id: over; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: gb.press(parent.modelData.k) }
            }
        }
    }
}
