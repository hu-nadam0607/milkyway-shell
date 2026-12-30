import QtQuick
import qs.core

// The blurred wallpapers of one screen. The main screen keeps its own in Theme; every other one gets a set
// like this, because a differently shaped screen shows a different part of the picture.
QtObject {
    property real k: 1                   // width of this screen compared to the main one
    property string wpGlass0: ""
    property string wpGlass1: ""
    readonly property point wpOrigin: Qt.point(Theme.wpOrigin.x * k, Theme.wpOrigin.y * k)       // where the wave starts
    function wpSetGlass(i, url, path) { if (i === 0) wpGlass0 = url; else wpGlass1 = url; }
}
