import QtQuick
import qs.components
import qs.core

// Row of choices for a Prefs key: options = [{ v: value, t: label }]
SetRow {
    id: ch
    property string key: ""
    property var options: []
    Repeater {
        model: ch.options
        PillButton {
            required property var modelData
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            bar: ch.bar; text: modelData.t
            lit: Prefs.o[ch.key] === modelData.v
            onClicked: Prefs.o[ch.key] = modelData.v
        }
    }
}
