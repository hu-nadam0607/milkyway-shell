import QtQuick
import qs.components
import qs.core

// A fresh notification, shown in the island for a few seconds
Item {
    id: it
    property var bar
    property bool shown: false
    // Long lines, such as the path of a screenshot, get a wider island
    implicitWidth: Math.max(420, Math.min(640, Math.ceil(Math.max(bodyT.implicitWidth, starT.implicitWidth + appT.implicitWidth + sumT.implicitWidth + 12, buttons.need)) + 88))
    implicitHeight: bar.notifActions.length > 0 ? 104 : 68
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Theme.ms(150); easing.type: Easing.OutCubic } }

    readonly property bool battery: bar.notifIcon === Theme.batteryLow
    Loader { x: 16; y: 14; active: it.battery && it.visible; sourceComponent: BatteryPulse { width: 40 } }
    AppIcon {
        visible: !it.battery
        x: 16; y: 14; width: 40
        tile: true
        accent: it.bar.accentColor
        name: it.bar.notifApp
        source: it.bar.notifIcon.length > 2 ? it.bar.notifIcon : ""
        glyph: it.bar.notifIcon.length === 2 ? it.bar.notifIcon : "󰂚"
    }
    Column {
        x: 66; y: 12
        width: parent.width - 86
        spacing: 3
        Row {
            width: parent.width
            spacing: 6
            Text { font.family: Theme.fontText; id: starT; text: "✦"; color: it.bar.accentColor; font.pixelSize: Theme.fsText }
            Text { font.family: Theme.fontText; id: appT; text: it.bar.notifApp; color: it.bar.accentColor; textFormat: Text.PlainText; font.pixelSize: Theme.fsText; font.bold: true }
            Text {
                font.family: Theme.fontText; id: sumT; width: parent.width - starT.width - appT.width - 12; elide: Text.ElideRight
                text: "•  " + it.bar.notifSummary; color: Theme.textPrimary; textFormat: Text.PlainText; font.pixelSize: Theme.fsText; font.bold: true
            }
        }
        Text {
            font.family: Theme.fontText; id: bodyT; width: parent.width; visible: text !== ""; text: it.bar.notifBody; color: Theme.textSecondary
            textFormat: Text.PlainText; font.pixelSize: Theme.fsText; elide: Text.ElideRight; maximumLineCount: 1
        }
    }
    NotifButtons {
        id: buttons
        x: 66; y: 63
        width: parent.width - 86
        single: true
        bar: it.bar; actions: it.bar.notifActions
        onPressed: action => it.bar.pressNotifRequested(action)
    }
}
