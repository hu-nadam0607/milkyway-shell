import QtQuick

// The endless row of cards; the wheel turns it
Item {
    id: strip
    property var picker
    property bool live: true
    clip: true
    readonly property real slim: 84
    readonly property real wide: 540
    readonly property real gap: 12
    readonly property real skew: 44
    readonly property int reach: Math.ceil((width - wide) / 2 / (slim + gap)) + 1

    Repeater {
        model: strip.picker.items
        PickerCard { picker: strip.picker; lane: strip; live: strip.live }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property real acc: 0
        onWheel: event => {
            acc += event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
            while (Math.abs(acc) >= 120) { const s = Math.sign(acc); strip.picker.index -= s; acc -= 120 * s; }
        }
    }
}
