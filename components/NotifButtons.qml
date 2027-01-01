import QtQuick

// What the sender of a notification offers to do. They wrap if there is no room, "single" keeps them in one row.
Flow {
    id: nb
    property var bar
    property var actions: []
    property bool single: false
    signal pressed(var action)
    readonly property int count: single ? Math.min(3, actions.length) : actions.length
    spacing: 6
    // In one row the short ones keep their width, and the long ones share what is left
    readonly property var wide: { const w = []; for (let i = 0; i < rep.count; i++) { const b = rep.itemAt(i); if (b) w.push(b.natural); } return w.sort((a, b) => a - b); }
    readonly property real need: wide.reduce((sum, w) => sum + w, 0) + Math.max(0, count - 1) * spacing
    readonly property real share: {
        let room = width - Math.max(0, wide.length - 1) * spacing;
        for (let i = 0; i < wide.length; i++) { if (wide[i] * (wide.length - i) > room) return Math.floor(room / (wide.length - i)); room -= wide[i]; }
        return width;
    }
    visible: count > 0
    Repeater {
        id: rep
        model: nb.count              // a number, so that a click isn't lost when the list changes meanwhile
        PillButton {
            required property int index
            readonly property var action: nb.actions[index] || null
            bar: nb.bar
            text: action ? action.text.replace(/\s+/g, " ").trim() : ""
            most: nb.single ? nb.share : nb.width
            onClicked: nb.pressed(action)
        }
    }
}
