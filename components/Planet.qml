import QtQuick
import qs.core

// A planet with the weather moving in its air, and the day as its orbit (planet.frag), the temperature in the middle.
// Used by the weather tab and the lock screen; whoever shows it moves t along.
ShaderEffect {
    id: planet

    property string fx: "cloudy"        // see WeatherData.fxFor
    property bool night: false
    property real t: 0
    property real now: -1               // time of day 0..1, negative = unknown
    property var sun: null              // { rise, down } as parts of the day
    property color c1: Theme.accent
    property color c2: Theme.accent
    property string text: ""

    // clouds, rain, snow, fog | wind, thunder, clear sky, drizzle | colour of the air
    readonly property var look: ({
        sun: [0.22, 0, 0, 0, 0, 0, 1, 0, "#2F6FB4"], partly: [0.62, 0, 0, 0, 0, 0, 0.6, 0, "#3568A6"],
        cloudy: [0.95, 0, 0, 0, 0, 0, 0, 0, "#4A5E80"], fog: [0.45, 0, 0, 1, 0, 0, 0, 0, "#56657C"],
        drizzle: [0.80, 0, 0, 0.3, 0, 0, 0, 1, "#465A78"], rain: [0.85, 1, 0, 0, 0, 0, 0, 0, "#2E4570"],
        thunder: [0.95, 0.8, 0, 0, 0, 1, 0, 0, "#322C5E"], wind: [0.70, 0, 0, 0, 1, 0, 0.2, 0, "#3B7384"],
        snow: [0.70, 0, 1, 0.25, 0, 0, 0, 0, "#5A7298"]
    }[fx] || [0.95, 0, 0, 0, 0, 0, 0, 0, "#4A5E80"])

    height: width
    property real px: width
    property real rise: sun ? sun.rise : 0
    property real down: sun ? sun.down : 0
    property real dark: night ? 1 : 0
    property vector4d w1: Qt.vector4d(look[0], look[1], look[2], look[3])
    property vector4d w2: Qt.vector4d(look[4], look[5], look[6], look[7])
    property color sky: Qt.tint(night ? Qt.darker(look[8], 1.5) : look[8], Qt.rgba(c1.r, c1.g, c1.b, 0.22))
    property color ink: Theme.ink
    fragmentShader: Qt.resolvedUrl("../shaders/planet.frag.qsb")

    Text {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: planet.text !== "" ? planet.width * 0.023 : 0       // the degree sign weighs nothing
        font.family: Theme.fontText
        text: planet.text || "–"
        color: "#FFFFFF"; font.pixelSize: Math.round(planet.width * 0.2); font.weight: Font.Bold
        style: Text.Raised; styleColor: "#66000000"
    }
}
