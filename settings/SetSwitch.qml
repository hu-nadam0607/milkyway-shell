import QtQuick
import qs.components
import qs.core

// Switch for a Prefs key ("invert" shows the opposite of the key)
SetRow {
    id: sw
    property string key: ""
    property bool invert: false
    readonly property bool val: Prefs.o[key] !== invert
    function flip() { Prefs.o[key] = !Prefs.o[key]; }
    clickable: true
    onClicked: flip()
    Toggle { bar: sw.bar; on: sw.val; anchors.verticalCenter: parent.verticalCenter; onToggled: sw.flip() }
}
