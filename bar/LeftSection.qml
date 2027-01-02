import QtQuick
import qs.components
import qs.core

// Galaxy button (launcher) and the workspaces
Item {
    id: ls
    property var bar
    property bool launcherMoving: false
    readonly property alias logoHovered: logoHover.hovered
    readonly property real end: capsule.x + capsule.width
    height: bar.barH

    Capsule {
        id: capsule
        x: 16 - inset
        anchors.verticalCenter: parent.verticalCenter
        bar: ls.bar
        shown: Prefs.o.capLeft
        hot: logoHover.hovered

        Row {
            height: parent.height
            spacing: 12
            GalaxyIcon {
                id: logo
                width: 28; height: 28
                scale: Prefs.o.capLeft && Prefs.capAny ? 0.88 : 1
                c1: ls.bar.accentColor
                c2: ls.bar.accent2Color
                // Holds still while the launcher is moving, so the two don't compete for frames
                property bool lit: false
                lively: logoHover.hovered || lit
                Connections { target: ls; function onLauncherMovingChanged() { if (!ls.launcherMoving) logo.lit = ls.bar.launcherOpen; } }
            }
            WorkspaceRow { visible: Prefs.o.barWs; bar: ls.bar; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    // Reaches into the corner of the screen. Has to come after the capsule, which would keep the pointer to itself
    Item {
        width: 52; height: parent.height
        HoverHandler { id: logoHover }
        TapHandler { enabled: !Prefs.o.edgeLauncher; onTapped: ls.bar.toggleLauncherRequested() }
    }
}
