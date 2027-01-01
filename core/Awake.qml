pragma Singleton
import QtQuick
import Quickshell

// Keep awake: no dimming, no locking, no dark screen by itself until it is switched off. Not remembered, so it can't be forgotten for days.
// The bar tells Niri (TopBar.qml), and through it every program that waits for idleness.
Singleton {
    property bool on: false
    readonly property string icon: "󰅶"
    function toggle() { on = !on; }
}
