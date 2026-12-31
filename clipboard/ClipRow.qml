import QtQuick
import qs.core

// One thing that was copied: a line of text, or a small picture
Item {
    id: row
    property int index: -1
    property var card
    property var list
    readonly property var item: card.hits[index] || null
    readonly property bool sel: index === list.selected
    visible: item !== null
    height: 46

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: e => { const p = mapToItem(row.list, e.x, e.y); row.list.pointAt(row.index, p.x, p.y); }
        onClicked: row.card.take(row.item)
    }
    Rectangle {
        id: pic
        visible: Boolean(row.item?.image)
        x: 14; anchors.verticalCenter: parent.verticalCenter
        width: 66; height: 38; radius: 6
        color: Theme.c("#22FFFFFF")
        Image {
            anchors.fill: parent; anchors.margins: 1
            source: row.item?.image && row.card.thumbs[row.item.id] ? "file://" + row.card.thumbs[row.item.id] : ""
            asynchronous: true; cache: false
            fillMode: Image.PreserveAspectFit
        }
    }
    Text {
        anchors.left: parent.left; anchors.leftMargin: pic.visible ? 92 : 16
        anchors.right: x.left; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.fontText; font.pixelSize: Theme.fsText
        text: (row.item?.text || "") + (row.item?.name ? "   " + row.item.name : "")
        textFormat: Text.PlainText
        color: row.sel ? Theme.c("#FFFFFF") : Theme.c("#D0D8E0")
        maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight
    }
    Text {
        id: x
        anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.fontText; font.pixelSize: Theme.fsText
        text: "✕"; opacity: row.sel ? 1 : 0
        color: Theme.c("#9FB2C6")
        MouseArea { anchors.fill: parent; anchors.margins: -10; enabled: row.sel; cursorShape: Qt.PointingHandCursor; onClicked: row.card.forget(row.item) }
    }
}
