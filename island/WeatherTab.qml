import QtQuick
import qs.components
import qs.core
import qs.services

// Weather tab, with data from Open-Meteo (no API key needed): a planet with the weather in its air and the day as its orbit
// (planet.frag), the details beside it, five days below. Draws only while visible; the island calls step().
Column {
    id: wt

    required property var bar
    property bool active: false
    property string previewFx: ""      // for demos: overrides the real weather

    readonly property var cur: wd.cur
    readonly property bool night: previewFx === "" && wd.night
    readonly property string fx: previewFx !== "" ? previewFx : wd.fx

    readonly property int pace: 2
    property real t: 40
    property real now: -1
    function step(dt) {
        now = wd.sun ? wd.dayPart() : -1;
        if (!Theme.lean) t = (t + dt) % 7200;
    }

    // Temperatures of the five days share one scale
    readonly property real coldest: Math.min(...wd.days.map(d => d.lo))
    readonly property real warmest: Math.max(...wd.days.map(d => d.hi))
    function at(v) { return warmest > coldest ? (v - coldest) / (warmest - coldest) : 0.5; }
    function clock(part) { const m = Math.round(part * 1440); return Math.floor(m / 60) + ":" + String(m % 60).padStart(2, "0"); }

    spacing: 8

    onActiveChanged: if (!active) previewFx = ""

    WeatherData { id: wd; active: wt.active }

    Card {
        width: wt.width
        height: 240

        ShaderEffect {
            id: planet
            x: 12; y: 10
            width: 220; height: 220
            // clouds, rain, snow, fog | wind, thunder, clear sky, drizzle | colour of the air
            readonly property var look: ({
                sun: [0.22, 0, 0, 0, 0, 0, 1, 0, "#2F6FB4"], partly: [0.62, 0, 0, 0, 0, 0, 0.6, 0, "#3568A6"],
                cloudy: [0.95, 0, 0, 0, 0, 0, 0, 0, "#4A5E80"], fog: [0.45, 0, 0, 1, 0, 0, 0, 0, "#56657C"],
                drizzle: [0.80, 0, 0, 0.3, 0, 0, 0, 1, "#465A78"], rain: [0.85, 1, 0, 0, 0, 0, 0, 0, "#2E4570"],
                thunder: [0.95, 0.8, 0, 0, 0, 1, 0, 0, "#322C5E"], wind: [0.70, 0, 0, 0, 1, 0, 0.2, 0, "#3B7384"],
                snow: [0.70, 0, 1, 0.25, 0, 0, 0, 0, "#5A7298"]
            }[wt.fx] || [0.95, 0, 0, 0, 0, 0, 0, 0, "#4A5E80"])
            property real t: wt.t
            property real px: width
            property real now: wt.now
            property real rise: wd.sun ? wd.sun.rise : 0
            property real down: wd.sun ? wd.sun.down : 0
            property real night: wt.night ? 1 : 0
            property real spare: 0
            property vector4d w1: Qt.vector4d(look[0], look[1], look[2], look[3])
            property vector4d w2: Qt.vector4d(look[4], look[5], look[6], look[7])
            property color sky: Qt.tint(wt.night ? Qt.darker(look[8], 1.5) : look[8], wt.bar.alphaColor(wt.bar.accentColor, 0.22))
            property color c1: wt.bar.accentColor
            property color c2: wt.bar.accent2Color
            property color ink: Theme.ink
            fragmentShader: Qt.resolvedUrl("../shaders/planet.frag.qsb")
        }
        Text {
            anchors.centerIn: planet
            anchors.horizontalCenterOffset: wt.cur ? 5 : 0       // the degree sign weighs nothing
            font.family: Theme.fontText
            text: wt.cur ? Math.round(wt.cur.temperature_2m) + "°" : "–"
            color: "#FFFFFF"; font.pixelSize: 44; font.weight: Font.Bold
            style: Text.Raised; styleColor: "#66000000"
        }

        Column {
            anchors.left: planet.right
            anchors.leftMargin: 24
            anchors.right: parent.right
            anchors.rightMargin: 24
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14

            Row {
                spacing: 8
                Text { font.family: Theme.fontText; text: "✦"; color: wt.bar.accentColor; font.pixelSize: Theme.fsText }
                Text { font.family: Theme.fontText; text: wd.city; color: wt.bar.accentColor; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
            }
            Text {
                font.family: Theme.fontText
                width: parent.width
                text: wt.cur ? wd.label(wt.cur.weather_code) : (wd.error !== "" ? Tr.t("Nincs adat") : Tr.t("Betöltés…"))
                color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsDisplay; font.weight: Font.Bold; elide: Text.ElideRight
            }
            Text {
                font.family: Theme.fontText
                width: parent.width
                visible: wd.error !== ""
                text: wd.error
                color: Theme.c("#FFD166"); font.pixelSize: Theme.fsText; wrapMode: Text.WordWrap
            }
            Grid {
                width: parent.width
                columns: 3
                rowSpacing: 12
                visible: wt.cur !== null
                Repeater {
                    model: wt.cur ? [
                        { k: Tr.t("Hőérzet"), v: Math.round(wt.cur.apparent_temperature) + "°" },
                        { k: Tr.t("Szél"), v: Math.round(wt.cur.wind_speed_10m) + " km/h" },
                        { k: Tr.t("Széllökés"), v: Math.round(wt.cur.wind_gusts_10m) + " km/h" },
                        { k: Tr.t("Páratartalom"), v: Math.round(wt.cur.relative_humidity_2m) + "%" },
                        { k: Tr.t("Csapadék"), v: wt.cur.precipitation + " mm" }
                    ].concat(wd.sun ? [wt.now >= wd.sun.rise && wt.now < wd.sun.down
                        ? { k: Tr.t("Napnyugta"), v: wt.clock(wd.sun.down) } : { k: Tr.t("Napkelte"), v: wt.clock(wd.sun.rise) }] : []) : []
                    Column {
                        required property var modelData
                        width: parent.width / 3
                        spacing: 1
                        Text { font.family: Theme.fontText; text: modelData.k; color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }
                        Text { font.family: Theme.fontText; text: modelData.v; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: wd.error !== ""
            cursorShape: Qt.PointingHandCursor
            onClicked: wd.refresh(true)
        }
    }

    Row {
        spacing: 8
        Repeater {
            model: wd.days
            Card {
                id: dc
                required property var modelData
                width: (wt.width - 32) / 5
                height: 74
                Text {
                    id: ic
                    x: 10; y: 8
                    text: wd.icon(wd.fxFor(dc.modelData.code, 0, 0), false)
                    font.family: Theme.fontMono; font.pixelSize: 20; color: wt.bar.accentColor
                }
                Text { font.family: Theme.fontText; anchors.left: ic.right; anchors.leftMargin: 6; anchors.verticalCenter: ic.verticalCenter; text: dc.modelData.name; color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
                Text { anchors.right: rain.left; anchors.rightMargin: 1; anchors.verticalCenter: ic.verticalCenter; text: "󰖌"; font.family: Theme.fontMono; font.pixelSize: 11; color: rain.color }
                Text { id: rain; font.family: Theme.fontText; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: ic.verticalCenter; text: dc.modelData.rain + "%"; color: Theme.c("#8FB8E8"); font.pixelSize: Theme.fsText }
                // From the coldest to the warmest hour, on the scale of the five days
                Item {
                    x: 11; y: 44
                    width: parent.width - 22; height: 18
                    Text { id: lo; font.family: Theme.fontText; anchors.verticalCenter: parent.verticalCenter; text: dc.modelData.lo + "°"; color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText }
                    Text { id: hi; font.family: Theme.fontText; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: dc.modelData.hi + "°"; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
                    Item {
                        id: scale
                        anchors.left: lo.right; anchors.leftMargin: 7
                        anchors.right: hi.left; anchors.rightMargin: 10
                        height: parent.height
                        readonly property real a: width * wt.at(dc.modelData.lo)
                        readonly property real b: width * wt.at(dc.modelData.hi)
                        Rectangle { width: parent.width; height: 2; radius: 1; anchors.verticalCenter: parent.verticalCenter; color: Theme.c("#26FFFFFF") }
                        Rectangle {
                            x: scale.a; width: Math.max(4, scale.b - scale.a); height: 4; radius: 2; anchors.verticalCenter: parent.verticalCenter
                            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: wt.bar.alphaColor(wt.bar.accentColor, 0.15) } GradientStop { position: 1; color: wt.bar.accent2Color } }
                        }
                        Rectangle { x: scale.b - 4; width: 8; height: 8; radius: 4; color: Theme.c("#FFFFFF"); anchors.verticalCenter: parent.verticalCenter }
                    }
                }
            }
        }
    }
}
