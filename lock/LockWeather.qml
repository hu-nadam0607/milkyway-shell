import QtQuick
import qs.components
import qs.core
import qs.services

// The planet of the weather tab with a few figures beside it, and the next five days
Column {
    id: lw
    property var view
    spacing: 8
    WeatherData { id: weather; active: true }

    LockCard {
        width: parent.width
        height: parent.height - forecast.height - lw.spacing
        Planet {
            id: planet
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(parent.height - 20, parent.width * 0.58)
            fx: weather.fx
            night: weather.night
            t: lw.view.t
            now: weather.sun ? (lw.view.now, weather.dayPart()) : -1
            sun: weather.sun
            c1: lw.view.accent
            c2: lw.view.accent2
            text: weather.cur ? Math.round(weather.cur.temperature_2m) + "°" : ""
        }
        Column {
            anchors.left: planet.right; anchors.leftMargin: 12
            anchors.right: parent.right; anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7
            Text {
                font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight; text: "✦ " + weather.city; color: lw.view.accent
                font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
            }
            Text {
                font.family: Theme.fontText
                width: parent.width
                text: weather.cur ? weather.label(weather.cur.weather_code) : (weather.error !== "" ? Tr.t("No weather data") : Tr.t("Loading…"))
                color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText + 3; font.weight: Font.Bold; wrapMode: Text.WordWrap
            }
            Item { width: 1; height: 1 }
            Repeater {
                model: weather.cur ? [
                    { k: Tr.t("Feels like"), v: Math.round(weather.cur.apparent_temperature) + "°" },
                    { k: Tr.t("Wind"), v: Math.round(weather.cur.wind_speed_10m) + " km/h" },
                    { k: Tr.t("Humidity"), v: Math.round(weather.cur.relative_humidity_2m) + "%" },
                    { k: Tr.t("Precipitation"), v: weather.cur.precipitation + " mm" }
                ] : []
                Item {
                    required property var modelData
                    width: parent.width; height: 17
                    Text { font.family: Theme.fontText; text: modelData.k; color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }
                    Text { font.family: Theme.fontText; anchors.right: parent.right; text: modelData.v; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
                }
            }
        }
    }
    LockCard {
        id: forecast
        width: parent.width
        height: 104
        Row {
            anchors.centerIn: parent
            width: parent.width - 12
            Repeater {
                model: weather.days
                delegate: Column {
                    id: dc
                    required property var modelData
                    width: parent.width / 5
                    spacing: 2
                    Text {
                        font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; text: dc.modelData.name
                        color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter; text: weather.icon(weather.fxFor(dc.modelData.code, 0, 0), false)
                        font.family: Theme.fontMono; font.pixelSize: 22; color: lw.view.accent
                    }
                    WarmthBar {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 22; height: 12
                        from: weather.at(dc.modelData.lo)
                        to: weather.at(dc.modelData.hi)
                        c1: lw.view.accent
                        c2: lw.view.accent2
                    }
                    Item {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 16; height: 17
                        Text { font.family: Theme.fontText; text: dc.modelData.lo + "°"; color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText }
                        Text {
                            font.family: Theme.fontText; anchors.right: parent.right; text: dc.modelData.hi + "°"; color: Theme.c("#FFFFFF")
                            font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
}
