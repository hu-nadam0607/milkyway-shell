import QtQuick
import qs.components
import qs.core

// Now playing, tray, battery, connections, volume, brightness and the power button
Item {
    id: rs
    property var bar
    readonly property alias system: system
    readonly property alias powerHovered: power.hovered
    function step(dt) { media.step(dt); }
    function btCenter() { return btIcon.mapToItem(null, btIcon.width / 2, 0).x; }

    // --- For BarFit ---
    readonly property real rowW: row.width
    readonly property real labelsW: [battery, volume, bright].reduce((w, i) => w + (i.visible ? i.labelW : 0), 0)
    readonly property real trayMore: tray.visible && Prefs.o.trayCollapse && tray.open ? tray.full : 0
    // At rest: everything but the song, with its percentages
    readonly property real restW: row.width + (1 - labelled) * labelsW + (tray.visible ? (Prefs.o.trayCollapse ? 0 : tray.full) - tray.stretched : 0)
    readonly property bool songWanted: bar.mediaShown && Prefs.o.barMedia
    readonly property real songW: media.songW
    readonly property real songGrow: media.grow
    readonly property real noteW: media.noteW
    readonly property real noteNow: Math.min(1, 2 * media.here) * (media.noteW + row.spacing)      // free by the time it fades in
    property real labelled: bar.fit.tight ? 0 : 1
    Behavior on labelled { NumberAnimation { duration: Theme.ms(300); easing.type: Easing.OutCubic } }

    width: row.width
    height: bar.barH

    MediaLabel { id: media; wanted: rs.songWanted; bar: rs.bar; anchors.right: row.left; anchors.rightMargin: row.spacing; anchors.verticalCenter: parent.verticalCenter }

    Row {
        id: row
        rightPadding: 16 - system.inset
        height: parent.height
        spacing: 12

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
                    id: battery
                    labelled: rs.labelled
                    visible: Prefs.o.barBattery && Battery.there
                    bar: rs.bar; kind: "battery"; lit: true
                    tint: Battery.low ? Theme.batteryColor(0) : rs.bar.accentColor
                    icon: Battery.icon
                    label: Battery.pct + "%"
                }
                BarIcon { id: btIcon; visible: Prefs.o.barBt; bar: rs.bar; kind: "bt"; icon: rs.bar.btConnected ? "󰂱" : "󰂯"; lit: rs.bar.btConnected }
                BarIcon { visible: Prefs.o.barWifi; bar: rs.bar; kind: "wifi"; icon: "󰤨" }
                BarIcon {
                    id: volume
                    labelled: rs.labelled
                    readonly property var audio: rs.bar.sink ? rs.bar.sink.audio : null
                    visible: Prefs.o.barVolume
                    bar: rs.bar; kind: "audio"
                    icon: audio && audio.muted ? "󰖁" : "󰕾"
                    lit: !(audio && audio.muted)
                    label: !audio ? "--%" : (audio.muted ? "MUTE" : Math.round(audio.volume * 100) + "%")
                }
                BarIcon {
                    id: bright
                    labelled: rs.labelled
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
}
