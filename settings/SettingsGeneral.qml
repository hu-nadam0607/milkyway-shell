import QtQuick
import Quickshell.Io
import qs.components
import qs.core

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    property var hits: []
    property string note: ""
    spacing: 9

    SetChoice { bar: pg.bar; key: "lang"; icon: "󰗊"; title: Tr.t("Language"); sub: Tr.t("Language of the whole shell"); options: [{ v: "hu", t: "Magyar" }, { v: "en", t: "English" }] }
    SetSwitch { bar: pg.bar; key: "welcome"; icon: "󰋗"; title: Tr.t("Welcome screen at login"); sub: Tr.t("Open it any time from the launcher: > Welcome") }

    SetHead { bar: pg.bar; text: Tr.t("Weather location") }
    SetRow { bar: pg.bar; on: true; icon: "󰍎"; title: Prefs.o.city; sub: Tr.t("Shown in the Island and on the lock screen") }
    Row {
        width: parent.width; spacing: 9
        SearchField { id: ti; width: parent.width - go.width - 9; bar: pg.bar; hint: Tr.t("Search for another place"); onAccepted: pg.search() }
        PillButton { id: go; anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; main: true; text: geo.running ? Tr.t("Searching…") : Tr.t("Search"); onClicked: pg.search() }
    }
    Text { font.family: Theme.fontText; visible: pg.note !== ""; text: pg.note; color: Theme.c("#FFD166"); font.pixelSize: Theme.fsText }
    Repeater {
        model: pg.hits
        SetRow {
            required property var modelData
            bar: pg.bar; clickable: true; icon: "󰍎"
            title: modelData.name
            sub: [modelData.admin1, modelData.country].filter(x => x).join(", ")
            onClicked: pg.choose(modelData)
        }
    }
    Text {
        font.family: Theme.fontText; width: parent.width; wrapMode: Text.WordWrap
        text: Tr.t("The name you search for and the place you pick are sent to the weather service Open-Meteo."); color: Theme.c("#8FA2B8")
        font.pixelSize: Theme.fsText
    }

    // Done here rather than in the row, because clearing the list destroys the row itself
    function choose(d) {
        Prefs.o.lat = d.latitude; Prefs.o.lon = d.longitude; Prefs.o.city = d.name;
        ti.text = "";
        pg.win.refocus();
        pg.hits = [];
    }
    function search() {
        const q = ti.text.trim();
        if (q.length < 2 || geo.running) return;
        pg.note = "";
        geo.command = ["curl", "-sSfG", "--max-time", "10", "https://geocoding-api.open-meteo.com/v1/search", "--data-urlencode", "name=" + q, "-d", "count=5&language=" + Prefs.o.lang];
        geo.running = true;
    }
    Process {
        id: geo
        stdout: StdioCollector {
            onStreamFinished: {
                try { pg.hits = JSON.parse(this.text).results || []; pg.note = pg.hits.length ? "" : Tr.t("No such place"); }
                catch (e) { pg.hits = []; pg.note = Tr.t("Search is unavailable, try again later"); }
            }
        }
    }
}
