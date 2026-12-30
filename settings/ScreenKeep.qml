import QtQuick
import Quickshell.Wayland
import qs.components
import qs.core

// "Keep these settings?" after a change of the screens, with the seconds running out
DropCard {
    id: win
    required property var setup          // ScreenSetup
    open: setup.asking
    WlrLayershell.namespace: "milkyway-keep"
    onDismissed: setup.answer(false)
    onConfirmed: setup.answer(true)

    DropCardHead { bar: win.bar; icon: "󰍹"; title: Tr.t("Keep these settings?"); text: Tr.f("The previous ones return in %1 seconds.", win.setup.left) }
    Rectangle {
        width: parent.width; height: 4; radius: 2; color: Theme.c("#1CFFFFFF")
        Rectangle {
            height: 4; radius: 2; color: win.bar.accentColor
            width: parent.width * win.setup.left / 15
            Behavior on width { NumberAnimation { duration: Theme.ms(300); easing.type: Easing.OutCubic } }
        }
    }
    Row {
        anchors.right: parent.right
        spacing: 8
        PillButton { bar: win.bar; text: Tr.t("Go back") + "  (Esc)"; onClicked: win.setup.answer(false) }
        PillButton { bar: win.bar; main: true; text: Tr.t("Keep") + "  (Enter)"; onClicked: win.setup.answer(true) }
    }
}
