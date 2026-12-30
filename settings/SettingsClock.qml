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

    SetHead { bar: pg.bar; text: Tr.t("Óra") }
    SetSwitch { bar: pg.bar; key: "clockDate"; icon: "󰃭"; title: Tr.t("Dátum az óra mellett"); sub: Tr.t("Az Island kapszulájában") }

    SetHead { bar: pg.bar; text: Tr.t("Időjárás helye") }
    SetRow { bar: pg.bar; on: true; icon: "󰍎"; title: Prefs.o.city; sub: Tr.t("Az Island és a képernyőzár is ezt mutatja") }
    Row {
        width: parent.width; spacing: 9
        Rectangle {
            width: parent.width - go.width - 9; height: 34; radius: 10
            color: Theme.c("#33000000"); border.width: 1; border.color: ti.activeFocus ? pg.bar.alphaColor(pg.bar.accentColor, 0.7) : Theme.c("#2AFFFFFF")
            Text { font.family: Theme.fontText; visible: ti.text === ""; x: 12; anchors.verticalCenter: parent.verticalCenter; text: Tr.t("Másik település keresése"); color: Theme.c("#7F93A9"); font.pixelSize: Theme.fsText }
            TextInput {
                font.family: Theme.fontText
                id: ti
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter; clip: true
                color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText
                onAccepted: pg.search()
            }
        }
        PillButton { id: go; anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; main: true; text: geo.running ? Tr.t("Keresés…") : Tr.t("Keresés"); onClicked: pg.search() }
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
    Text { font.family: Theme.fontText; width: parent.width; wrapMode: Text.WordWrap; text: Tr.t("A keresett név és a kiválasztott hely az Open-Meteo időjárás-szolgáltatóhoz megy."); color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText }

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
                try { pg.hits = JSON.parse(this.text).results || []; pg.note = pg.hits.length ? "" : Tr.t("Nincs ilyen település"); }
                catch (e) { pg.hits = []; pg.note = Tr.t("Nem érhető el a kereső, próbáld újra később"); }
            }
        }
    }
}
