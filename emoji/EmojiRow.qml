import QtQuick
import qs.core

// One row of the picker. The cells stay the same while scrolling, only what they show changes.
Item {
    id: row
    property int index: -1
    property var card
    property var list
    readonly property var cells: card.grid[index] || []
    visible: cells.length > 0

    Rectangle {
        visible: row.card.last.length > 0 && row.cells === row.card.last
        anchors.fill: parent; radius: 10
        color: Theme.c("#12FFFFFF")
    }
    Rectangle {
        visible: row.index === row.list.selected
        x: row.card.col * row.card.cell + 1
        width: row.card.cell - 2; height: parent.height; radius: 10
        color: row.card.bar.alphaColor(row.card.bar.accentColor, 0.32)
        border.width: 1; border.color: row.card.bar.alphaColor(row.card.bar.accentColor, 0.8)
    }
    Repeater {
        model: row.card.across
        Text {
            required property int index
            x: index * row.card.cell
            width: row.card.cell; height: row.height
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.family: "Noto Color Emoji"; font.pixelSize: 24
            textFormat: Text.PlainText
            text: row.cells[index]?.c || ""
        }
    }
    MouseArea {
        function at(x) { return Math.floor(x / row.card.cell); }
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: e => {
            const p = mapToItem(row.list, e.x, e.y), c = at(e.x);
            if (c < row.cells.length && row.list.pointAt(row.index, p.x, p.y)) row.card.col = c;
        }
        onClicked: e => row.card.take(row.cells[at(e.x)])
    }
}
