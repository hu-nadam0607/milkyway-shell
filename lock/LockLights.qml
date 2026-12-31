import QtQuick
import qs.core
import qs.services

// Whether Num Lock and Caps Lock are on. Caps Lock warns, because it spoils passwords.
Row {
    id: ll
    property var view
    spacing: 8
    opacity: keys.last !== null ? 1 : 0          // no keyboard with lights, nothing to tell
    LockKeys { id: keys }

    Repeater {
        model: ["num", "caps"]
        Rectangle {
            id: chip
            required property string modelData
            readonly property bool caps: modelData === "caps"
            readonly property bool on: keys.last !== null && keys.last[caps ? 0 : 1]
            readonly property color lamp: caps ? Theme.c("#FFD166") : ll.view.accent
            width: line.implicitWidth + 22; height: 28; radius: 14
            color: on ? ll.view.tint(lamp, 0.20) : Theme.c("#12FFFFFF")
            border.width: 1
            border.color: on ? ll.view.tint(lamp, 0.65) : Theme.c("#1AFFFFFF")
            Behavior on color { ColorAnimation { duration: 160 } }
            Row {
                id: line
                height: parent.height
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                Text {
                    anchors.verticalCenter: parent.verticalCenter; text: chip.caps ? "󰪛" : "󰎠"; font.family: Theme.fontMono
                    font.pixelSize: Theme.fsIcon; color: chip.on ? chip.lamp : Theme.c("#8E9AAF")
                }
                Text {
                    font.family: Theme.fontText; anchors.verticalCenter: parent.verticalCenter
                    text: (chip.caps ? "Caps Lock: " : "Num Lock: ") + (chip.on ? Tr.t("On") : Tr.t("Off")).toLowerCase()
                    color: chip.on ? Theme.c("#FFFFFF") : Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText
                    font.weight: chip.on ? Font.DemiBold : Font.Normal
                }
            }
        }
    }
}
