import QtQuick
import qs.core

// The message icon of the notification tab. The frame shows it at rest, the panel carries it along while open.
Text {
    property var bar
    property bool lit: false
    property bool small: false           // on the bare frame, without a tab around it
    text: bar.notifCount > 0 ? "󰍩" : "󰍥"
    font.family: Theme.fontMono; font.pixelSize: small ? 9 : 13
    color: lit ? bar.accentColor : Theme.c("#8FA0B4")
    Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
}
