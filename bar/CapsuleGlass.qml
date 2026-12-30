import QtQuick
import qs.core

// The look shared by every capsule on the bar, the closed island included. Change it here and all of them follow.
Rectangle {
    property var bar
    property bool hot: false         // pointer on it, or its panel is open
    property real pulse: 0           // 0-1, flash on a workspace switch
    radius: height / 2
    color: Theme.c("#8005070E")
    border.width: 1
    border.color: bar.alphaColor(bar.accentColor, Math.max(lit, 0.4 * Math.min(1, pulse * 100) + pulse * 0.6))
    property real lit: hot ? 0.55 : 0.20
    Behavior on lit { NumberAnimation { duration: Theme.ms(180) } }
}
