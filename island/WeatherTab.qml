import QtQuick
import qs.components
import qs.core
import qs.services

// Weather tab, with data from Open-Meteo (no API key needed): a planet with the weather in its air and the day as its orbit
// (Planet), the details beside it, five days below. Draws only while visible; the island calls step().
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

    spacing: 8

    onActiveChanged: if (!active) previewFx = ""

    WeatherData { id: wd; active: wt.active }

    Card {
        width: wt.width
        height: 240

        Planet {
            id: planet
            x: 12; y: 10
            width: 220
            fx: wt.fx
            night: wt.night
            t: wt.t
            now: wt.now
            sun: wd.sun
            c1: wt.bar.accentColor
            c2: wt.bar.accent2Color
            text: wt.cur ? Math.round(wt.cur.temperature_2m) + "°" : ""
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
                text: wt.cur ? wd.label(wt.cur.weather_code) : (wd.error !== "" ? Tr.t("No data") : Tr.t("Loading…"))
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
                        { k: Tr.t("Feels like"), v: Math.round(wt.cur.apparent_temperature) + "°" },
                        { k: Tr.t("Wind"), v: Math.round(wt.cur.wind_speed_10m) + " km/h" },
                        { k: Tr.t("Gusts"), v: Math.round(wt.cur.wind_gusts_10m) + " km/h" },
                        { k: Tr.t("Humidity"), v: Math.round(wt.cur.relative_humidity_2m) + "%" },
                        { k: Tr.t("Precipitation"), v: wt.cur.precipitation + " mm" }
                    ].concat(wd.sun ? [wt.now >= wd.sun.rise && wt.now < wd.sun.down
                        ? { k: Tr.t("Sunset"), v: wd.clock(wd.sun.down) } : { k: Tr.t("Sunrise"), v: wd.clock(wd.sun.rise) }] : []) : []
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
                Text {
                    font.family: Theme.fontText; anchors.left: ic.right; anchors.leftMargin: 6; anchors.verticalCenter: ic.verticalCenter
                    text: dc.modelData.name; color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                }
                Text { anchors.right: rain.left; anchors.rightMargin: 1; anchors.verticalCenter: ic.verticalCenter; text: "󰖌"; font.family: Theme.fontMono; font.pixelSize: 11; color: rain.color }
                Text {
                    id: rain; font.family: Theme.fontText; anchors.right: parent.right; anchors.rightMargin: 10
                    anchors.verticalCenter: ic.verticalCenter; text: dc.modelData.rain + "%"; color: Theme.c("#8FB8E8"); font.pixelSize: Theme.fsText
                }
                // From the coldest to the warmest hour, on the scale of the five days
                Item {
                    x: 11; y: 44
                    width: parent.width - 22; height: 18
                    Text { id: lo; font.family: Theme.fontText; anchors.verticalCenter: parent.verticalCenter; text: dc.modelData.lo + "°"; color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText }
                    Text {
                        id: hi; font.family: Theme.fontText; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        text: dc.modelData.hi + "°"; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                    }
                    WarmthBar {
                        anchors.left: lo.right; anchors.leftMargin: 7
                        anchors.right: hi.left; anchors.rightMargin: 10
                        height: parent.height
                        from: wd.at(dc.modelData.lo)
                        to: wd.at(dc.modelData.hi)
                        c1: wt.bar.accentColor
                        c2: wt.bar.accent2Color
                    }
                }
            }
        }
    }
}
