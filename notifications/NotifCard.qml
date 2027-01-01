import QtQuick
import qs.components
import qs.core

// One notification. Drag it to the right, or flick it, to throw it away; a click opens what it was about.
Item {
    id: row
    property var win
    required property int index
    required property string key
    required property string app
    required property string summary
    required property string body
    required property double time
    required property string icon
    width: ListView.view.width
    height: card.height + 8
    readonly property var buttons: win.buttonsOf(key)
    readonly property bool hovered: ma.containsMouse || over.hovered

    readonly property real slide: Math.max(0, Math.min(1, (card.x - 16) / 134))
    Text {
        // The bin that shows up from under the card
        x: 30; anchors.verticalCenter: card.verticalCenter
        text: "󰩹"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL
        color: row.slide > 0.62 ? Theme.c("#FF6B7A") : Theme.c("#8FA2B8")
        opacity: row.slide
        scale: 0.7 + 0.4 * row.slide
    }

    Rectangle {
        id: card
        x: 16
        width: row.width - 32
        height: Math.max(62, col.implicitHeight + 24)
        radius: 15
        color: row.hovered || ma.drag.active ? Theme.c("#20FFFFFF") : Theme.c("#12FFFFFF")
        border.width: 1
        border.color: ma.drag.active ? row.win.bar.alphaColor(row.win.bar.accentColor, 0.9) : (row.hovered ? row.win.bar.alphaColor(row.win.bar.accentColor, 0.5) : Theme.c("#1AFFFFFF"))
        opacity: 1 - 0.75 * Math.max(0, Math.min(1, (x - 16) / width))
        rotation: Math.max(0, x - 16) * 0.012
        transformOrigin: Item.BottomLeft
        Behavior on color { ColorAnimation { duration: Theme.ms(130) } }
        Behavior on border.color { ColorAnimation { duration: Theme.ms(130) } }

        AppIcon {
            x: 12; y: 12; width: 38
            tile: true
            accent: row.icon === Theme.batteryLow ? Theme.batteryColor(0) : row.win.bar.accentColor
            name: row.app
            source: row.icon.length > 2 ? row.icon : ""
            glyph: row.icon.length === 2 ? row.icon : "󰂚"
        }
        Column {
            id: col
            x: 60; y: 12
            width: parent.width - 76
            spacing: 2
            Item {
                width: parent.width; height: appT.implicitHeight
                Text {
                    font.family: Theme.fontText; id: appT; width: parent.width - 80; elide: Text.ElideRight; text: row.app; textFormat: Text.PlainText
                    color: row.win.bar.accentColor; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                }
                Text { font.family: Theme.fontText; anchors.right: parent.right; text: row.win.ago(row.time); color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText }
            }
            Text {
                font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight; text: row.summary; textFormat: Text.PlainText
                color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
            }
            Text {
                font.family: Theme.fontText; width: parent.width; visible: text !== ""; wrapMode: Text.Wrap; maximumLineCount: 4
                elide: Text.ElideRight; text: row.body; textFormat: Text.PlainText; color: Theme.c("#C2D0E0"); font.pixelSize: Theme.fsText
            }
            Item { width: 1; height: 5; visible: row.buttons.length > 0 }
            NotifButtons {
                width: parent.width
                bar: row.win.bar; actions: row.buttons
                onPressed: action => row.win.pressRequested(action)
                HoverHandler { id: over }
            }
        }

        NumberAnimation { id: back; target: card; property: "x"; to: 16; duration: Theme.ms(300); easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        NumberAnimation {
            id: fly
            property bool drop: true
            target: card; property: "x"; to: row.width + 60; duration: Theme.ms(210); easing.type: Easing.InQuad
            onFinished: if (drop) row.win.removeRequested(row.key)
        }
        Timer {
            id: flyDelay
            interval: Math.min(10, Math.max(0, row.index - Math.max(0, ListView.view ? ListView.view.indexAt(30, ListView.view.contentY + 5) : 0))) * 38 + 1
            onTriggered: { fly.drop = false; fly.start(); }
        }
        Connections { target: row.win; function onFlyAll() { flyDelay.start(); } }
    }

    MouseArea {
        id: ma
        z: -1                // under the card, whose buttons come first
        // Drag to the right with the left button; far enough or fast enough and it's gone
        x: 16; width: card.width; height: card.height
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        enabled: !fly.running && !row.win.clearing
        preventStealing: drag.active
        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        drag.target: card
        drag.axis: Drag.XAxis
        drag.minimumX: 16
        drag.maximumX: row.width + 60
        drag.threshold: 6
        property real speed: 0
        property real lastX: 0
        property real lastT: 0
        property bool moved: false
        onPressed: m => { back.stop(); speed = 0; moved = false; lastX = m.x; lastT = Date.now(); }
        onPositionChanged: m => {
            if (!pressed) return;
            if (drag.active) moved = true;
            const t = Date.now(), dt = t - lastT;
            if (dt >= 8) { speed = 0.5 * speed + 0.5 * (m.x - lastX) / dt; lastX = m.x; lastT = t; }
        }
        onReleased: {
            const dx = card.x - 16, v = Date.now() - lastT > 90 ? 0 : speed;
            if (dx > 120 || (dx > 24 && v > 0.7)) fly.start();
            else if (dx > 0) back.start();
        }
        onCanceled: back.start()
        onClicked: if (!moved) row.win.activateRequested(row.key)
    }
}
