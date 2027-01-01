import QtQuick
import qs.components
import qs.core

// Now playing, tray, battery, connections, volume, brightness and the power button
Row {
    id: rs
    property var bar
    readonly property alias system: system
    readonly property alias powerHovered: power.hovered
    function step(dt) { media.step(dt); }
    function btCenter() { return btIcon.mapToItem(null, btIcon.width / 2, 0).x; }

    rightPadding: 16 - system.inset
    height: bar.barH
    spacing: 12

    MediaLabel { id: media; visible: rs.bar.mediaShown && Prefs.o.barMedia; bar: rs.bar; anchors.verticalCenter: parent.verticalCenter }

    // Keep awake and Do not disturb; a click lifts them
    Glyph {
        visible: Awake.on
        text: Awake.icon; color: rs.bar.accent2Color
        TapHandler { onTapped: Awake.on = false }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }
    Glyph {
        visible: Prefs.o.dnd
        text: "󰂛"; color: rs.bar.accent2Color
        TapHandler { onTapped: Prefs.o.dnd = false }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    Capsule {
        visible: tray.count > 0 || rs.bar.usbShown
        anchors.verticalCenter: parent.verticalCenter
        bar: rs.bar
        shown: Prefs.o.capTray
        pad: 4
        stretched: tray.stretched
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
        hot: rs.bar.powerMenuOpen && rs.bar.powerJoined
        well: rs.bar.powerWell
        Row {
            height: parent.height
            spacing: system.on ? 7 : 12
            BarIcon {
                visible: Prefs.o.barBattery && Battery.there
                bar: rs.bar; kind: "battery"; lit: true
                tint: Battery.low ? Theme.batteryColor(0) : rs.bar.accentColor
                icon: Battery.icon
                label: Battery.pct + "%"
            }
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
            BarIcon {
                visible: Prefs.o.barBright && Bright.main !== ""
                bar: rs.bar; kind: "bright"; lit: true
                icon: Bright.icon(Bright.level)
                label: Bright.level + "%"
            }
            Rectangle { width: 1; height: 16; color: Theme.c("#22FFFFFF"); anchors.verticalCenter: parent.verticalCenter }
            PowerButton { id: power; bar: rs.bar }
        }
    }
}
