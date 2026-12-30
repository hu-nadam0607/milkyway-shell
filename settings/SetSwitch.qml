import QtQuick
import qs.components
import qs.core

// Switch for a Prefs key ("invert" shows the opposite of the key), or for one of another "store": { o, set(key, value) }
SetRow {
    id: sw
    property string key: ""
    property bool invert: false
    property var store: null
    readonly property bool val: Boolean((store ? store.o : Prefs.o)[key]) !== invert
    function flip() { if (store) store.set(key, !store.o[key]); else Prefs.o[key] = !Prefs.o[key]; }
    clickable: true
    onClicked: flip()
    Toggle { bar: sw.bar; on: sw.val; anchors.verticalCenter: parent.verticalCenter; onToggled: sw.flip() }
}
