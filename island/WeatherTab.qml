import QtQuick
import Quickshell.Widgets
import qs.core
import qs.services

// Weather tab, with data from Open-Meteo (no API key needed).
Column {
    id: wt

    required property var bar
    property bool active: false
    property string previewFx: ""      // for demos: overrides the real weather

    readonly property string city: wd.city
    readonly property var cur: wd.cur
    readonly property var days: wd.days
    readonly property string error: wd.error
    readonly property bool night: previewFx === "" && cur !== null && cur.is_day === 0
    readonly property string fx: previewFx !== "" ? previewFx : wd.fx

    spacing: 8

    onActiveChanged: if (!active) previewFx = ""

    WeatherData { id: wd; active: wt.active }

    ClippingRectangle {
        width: wt.width
        height: 160
        radius: 12
        color: Theme.light ? "#3C4D69" : "#12FFFFFF"     // the sky needs something dark behind it
        border.width: 1
        border.color: "#1AFFFFFF"

        WeatherScene {
            anchors.fill: parent
            fx: wt.fx
            night: wt.night
            running: wt.active
        }

        Column {
            anchors.left: parent.left
            anchors.leftMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text { font.family: Theme.fontText; text: "󰍎 " + wt.city; color: "#EAF2FB"; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
            Text {
                font.family: Theme.fontText
                text: wt.cur ? Math.round(wt.cur.temperature_2m) + "°" : "–"
                color: "#FFFFFF"; font.pixelSize: 46; font.weight: Font.Bold
                style: Text.Raised; styleColor: "#66000000"
            }
            Text {
                font.family: Theme.fontText
                text: wt.cur ? wd.label(wt.cur.weather_code) : (wt.error !== "" ? Tr.t("Nincs adat") : Tr.t("Betöltés…"))
                color: "#FFFFFF"; font.pixelSize: Theme.fsText; font.weight: Font.Medium
                style: Text.Raised; styleColor: "#66000000"
            }
        }

        Column {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7
            visible: wt.cur !== null
            Repeater {
                model: wt.cur ? [
                    { k: Tr.t("Hőérzet"), v: Math.round(wt.cur.apparent_temperature) + "°" },
                    { k: Tr.t("Szél"), v: Math.round(wt.cur.wind_speed_10m) + " km/h" },
                    { k: Tr.t("Széllökés"), v: Math.round(wt.cur.wind_gusts_10m) + " km/h" },
                    { k: Tr.t("Páratartalom"), v: Math.round(wt.cur.relative_humidity_2m) + "%" },
                    { k: Tr.t("Csapadék"), v: wt.cur.precipitation + " mm" }
                ] : []
                delegate: Row {
                    required property var modelData
                    spacing: 8
                    Text { font.family: Theme.fontText; width: 96; text: modelData.k; color: "#C2D0E0"; font.pixelSize: Theme.fsText; horizontalAlignment: Text.AlignRight }
                    Text { font.family: Theme.fontText; width: 72; text: modelData.v; color: "#FFFFFF"; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignRight }
                }
            }
        }

        Text {
            font.family: Theme.fontText
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            visible: wt.error !== ""
            text: wt.error
            color: "#FFD166"
            font.pixelSize: Theme.fsText
        }

        MouseArea {
            anchors.fill: parent
            enabled: wt.error !== ""
            cursorShape: Qt.PointingHandCursor
            onClicked: wd.refresh(true)
        }
    }

    Row {
        width: parent.width
        spacing: 8
        Repeater {
            model: wt.days
            delegate: Rectangle {
                required property var modelData
                width: (wt.width - 32) / 5
                height: 78
                radius: 12
                color: Theme.c("#12FFFFFF")
                border.width: 1
                border.color: Theme.c("#1AFFFFFF")
                Row {
                    anchors.centerIn: parent
                    spacing: 10
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: wd.icon(wd.fxFor(modelData.code, 0, 0), false)
                        font.family: Theme.fontMono; font.pixelSize: 24; color: wt.bar.accentColor
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text { font.family: Theme.fontText; text: modelData.name; color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
                        Text { font.family: Theme.fontText; text: modelData.hi + "° / " + modelData.lo + "°"; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText}
                        Text { font.family: Theme.fontText; text: "󰖌 " + modelData.rain + "%"; color: Theme.c("#8FB8E8"); font.pixelSize: Theme.fsText}
                    }
                }
            }
        }
    }
}
