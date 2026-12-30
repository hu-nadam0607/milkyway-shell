import QtQuick
import Quickshell.Widgets
import qs.core
import qs.island
import qs.services

// Current weather with its scene, and the next five days
Column {
    id: lw
    property var view
    spacing: 8
    WeatherData { id: weather; active: true }

    ClippingRectangle {
        width: parent.width
        height: parent.height - forecast.height - lw.spacing
        radius: 16
        color: Theme.light ? "#3C4D69" : "#12FFFFFF"     // the sky needs something dark behind it
        WeatherScene {
            anchors.fill: parent
            fx: weather.fx
            night: weather.night
        }
        Column {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text { font.family: Theme.fontText; text: "󰍎 " + weather.city; color: "#EAF2FB"; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
            Text {
                font.family: Theme.fontText
                text: weather.cur ? Math.round(weather.cur.temperature_2m) + "°" : "–"
                color: "#FFFFFF"; font.pixelSize: 68; font.weight: Font.Bold
                style: Text.Raised; styleColor: "#66000000"
            }
            Text {
                font.family: Theme.fontText
                text: weather.cur ? weather.label(weather.cur.weather_code) : (weather.error !== "" ? Tr.t("Nincs időjárásadat") : Tr.t("Betöltés…"))
                color: "#FFFFFF"; font.pixelSize: Theme.fsText; font.weight: Font.Medium
                style: Text.Raised; styleColor: "#66000000"
            }
        }
        Column {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9
            Repeater {
                model: weather.cur ? [
                    { k: Tr.t("Hőérzet"), v: Math.round(weather.cur.apparent_temperature) + "°" },
                    { k: Tr.t("Szél"), v: Math.round(weather.cur.wind_speed_10m) + " km/h" },
                    { k: Tr.t("Páratartalom"), v: Math.round(weather.cur.relative_humidity_2m) + "%" },
                    { k: Tr.t("Csapadék"), v: weather.cur.precipitation + " mm" }
                ] : []
                delegate: Column {
                    required property var modelData
                    anchors.right: parent.right
                    Text { font.family: Theme.fontText; anchors.right: parent.right; text: modelData.k; color: "#C2D0E0"; font.pixelSize: Theme.fsText}
                    Text { font.family: Theme.fontText; anchors.right: parent.right; text: modelData.v; color: "#FFFFFF"; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
                }
            }
        }
    }
    LockCard {
        id: forecast
        width: parent.width
        height: 90
        Row {
            anchors.centerIn: parent
            width: parent.width - 16
            Repeater {
                model: weather.days
                delegate: Column {
                    required property var modelData
                    width: parent.width / 5
                    spacing: 3
                    Text { font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; color: Theme.c("#A7B9CE"); font.pixelSize: Theme.fsText}
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: weather.icon(weather.fxFor(modelData.code, 0, 0), false); font.family: Theme.fontMono; font.pixelSize: 26; color: lw.view.accent }
                    Text { font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.hi + "° / " + modelData.lo + "°"; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText}
                }
            }
        }
    }
}
