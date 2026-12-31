import QtQuick
import qs.core

// The icon of the quick switches: on the tab at rest, carried along by the panel while open
Text {
    property var bar
    property bool lit: false
    property bool small: false           // on the bare frame, without a tab around it
    text: bar.recorder?.active ? "󰑊" : bar.gameMode ? "󰊗" : "󰒓"
    font.family: Theme.fontMono; font.pixelSize: small ? 9 : 13
    color: lit ? bar.accentColor : Theme.c("#8FA0B4")
    Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
}
