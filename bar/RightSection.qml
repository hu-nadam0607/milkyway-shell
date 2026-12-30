import QtQuick
import qs.core

// Now playing, tray, connections, volume and the power button
Row {
    id: rs
    property var bar
    readonly property alias powerHovered: power.hovered
    function step(dt) { media.step(dt); }
    function btCenter() { return btIcon.mapToItem(null, btIcon.width / 2, 0).x; }

    rightPadding: 16 - system.inset
    height: bar.barH
    spacing: 12

    MediaLabel { id: media; visible: rs.bar.mediaShown && Prefs.o.barMedia; bar: rs.bar; anchors.verticalCenter: parent.verticalCenter }

    // Do not disturb; a click lifts it
    Text {
        visible: Prefs.o.dnd
        anchors.verticalCenter: parent.verticalCenter
        text: "󰂛"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL; color: rs.bar.accent2Color
        TapHandler { onTapped: Prefs.o.dnd = false }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    Capsule {
        visible: tray.items.length > 0 || rs.bar.usbShown
        anchors.verticalCenter: parent.verticalCenter
        bar: rs.bar
        shown: Prefs.o.capTray
        pad: 4
        Row {
            height: parent.height
            spacing: 6
            TrayBox { id: tray; bar: rs.bar }
            // Only there while a USB drive is plugged in; stays put when the tray opens
            BarIcon { visible: rs.bar.usbShown; bar: rs.bar; kind: "usb"; icon: "󱊞"; lit: rs.bar.usbShown && rs.bar.usb.mounted }
        }
    }

    Capsule {
        id: system
        anchors.verticalCenter: parent.verticalCenter
        bar: rs.bar
        shown: Prefs.o.capSystem
        Row {
            height: parent.height
            spacing: Prefs.o.capSystem ? 7 : 12
            BarIcon { id: btIcon; visible: Prefs.o.barBt; bar: rs.bar; kind: "bt"; icon: rs.bar.btConnected ? "󰂱" : "󰂯"; lit: rs.bar.btConnected }
            BarIcon { visible: Prefs.o.barWifi; bar: rs.bar; kind: "wifi"; icon: "󰤨" }
            BarIcon {
                readonly property var audio: rs.bar.sink ? rs.bar.sink.audio : null
                visible: Prefs.o.barVolume
                bar: rs.bar; kind: "audio"
                icon: audio && audio.muted ? "󰖁" : "󰕾"
                lit: !(audio && audio.muted)
                label: !audio ? "--%" : (audio.muted ? "MUTE" : Math.round(audio.volume * 100) + "%")
            }
            Rectangle { width: 1; height: 15; color: Theme.c("#22FFFFFF"); anchors.verticalCenter: parent.verticalCenter }
            PowerButton { id: power; bar: rs.bar }
        }
    }
}
