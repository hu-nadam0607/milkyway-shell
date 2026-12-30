import QtQuick
import qs.components
import qs.core

// Search field with the best matches under it: find(words) gives [{ v: value, t: name, s: second line }]
Column {
    id: fd
    property var bar
    property string hint: ""
    property string icon: ""
    property int most: 5
    property var find: () => []
    property var hits: []
    signal picked(var v)
    width: parent ? parent.width : 0
    spacing: 7

    // Letters without their accents, so that "kepmegjelenito" finds it too
    function plain(s) { return s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }
    function look() { const q = fd.plain(field.text.trim()); fd.hits = q.length < 2 ? [] : fd.find(q).slice(0, fd.most); }
    // Clearing the list destroys the row that was clicked, so the value is taken first
    function pick(v) { field.text = ""; fd.picked(v); }

    SearchField { id: field; width: parent.width; bar: fd.bar; hint: fd.hint; onEdited: fd.look(); onAccepted: if (fd.hits.length > 0) fd.pick(fd.hits[0].v) }
    Repeater {
        model: fd.hits
        SetRow { required property var modelData; bar: fd.bar; icon: fd.icon; clickable: true; title: modelData.t; sub: modelData.s || ""; onClicked: fd.pick(modelData.v) }
    }
}
