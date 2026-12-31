import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core

// The welcome screen: dims the desktop and unfolds from the middle of the bar, like Settings does.
PanelWindow {
    id: win
    required property var bar
    property bool open: false
    signal closeRequested()
    signal gone()

    WelcomeText { id: texts }

    property bool ready: false
    Timer { interval: 60; running: true; onTriggered: win.ready = true }      // start moving once the window is there
    readonly property bool shown: open && ready
    readonly property real targetW: Math.min(1060, bar.scrW - 80)
    readonly property real targetH: Math.min(body.implicitHeight + 52, bar.scrH - bar.barH - 40)
    Morph { id: openM; to: win.shown ? 1 : 0; response: to > 0 ? 0.56 : 0.38; damping: to > 0 ? 0.84 : 1.0 }
    Morph { id: wideM; to: win.shown ? 1 : 0; response: to > 0 ? 0.44 : 0.44; damping: to > 0 ? 0.90 : 1.0 }
    readonly property real p: Math.max(0, openM.value)
    readonly property real dw: 150 + (targetW - 150) * Math.max(0, wideM.value)
    readonly property real dh: targetH * p
    onPChanged: if (p === 0 && ready && !open) win.gone()

    screen: bar.screen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "milkyway-welcome"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { width: win.open ? win.width : 0; height: win.open ? win.height : 0 }

    Rectangle {
        y: win.bar.barH; width: parent.width; height: parent.height - y
        color: "#000000"
        opacity: 0.5 * Math.min(1, win.p)
    }
    MouseArea { anchors.fill: parent; onClicked: win.closeRequested() }

    MorphSurface {
        anchors.fill: parent
        bar: win.bar
        edgeTop: win.bar.barH
        box: Qt.rect((win.width - win.dw) / 2, -300, win.dw, 300 + win.bar.barH + win.dh)
        fillet: Math.min(22, win.dh * 0.5)
        corner: Math.min(26, win.dh * 0.45)
        amount: Math.min(1, Math.max(0, (win.dh - 0.5) / 20))
    }

    FocusScope {
        x: (win.width - win.dw) / 2; y: win.bar.barH
        width: win.dw; height: win.dh
        clip: true
        focus: true
        Keys.onEscapePressed: win.closeRequested()
        Keys.onReturnPressed: win.closeRequested()
        Keys.onEnterPressed: win.closeRequested()
        MouseArea { anchors.fill: parent }        // clicks on the panel stay here

        Item {
            x: (win.dw - win.targetW) / 2
            width: win.targetW; height: win.targetH
            opacity: Math.max(0, Math.min(1, (win.p - 0.3) / 0.6))

            // A few stars behind the headline
            Repeater {
                model: 46
                Rectangle {
                    required property int index
                    function rnd(n) { const v = Math.sin((index + 1) * n) * 43758.5453; return v - Math.floor(v); }
                    x: 20 + rnd(12.9898) * (win.targetW - 40); y: 10 + rnd(78.233) * 178
                    width: 1 + rnd(37.719) * 1.8; height: width; radius: width / 2
                    color: index % 5 ? Theme.c("#FFFFFF") : win.bar.accent2Color
                    opacity: (0.12 + rnd(4.1414) * 0.5) * (1 - y / 230)
                }
            }

            // Language
            Row {
                anchors.right: parent.right; anchors.rightMargin: 26; y: 22
                spacing: 6
                PillButton { bar: win.bar; text: "Magyar"; lit: !Tr.en; onClicked: Prefs.o.lang = "hu" }
                PillButton { bar: win.bar; text: "English"; lit: Tr.en; onClicked: Prefs.o.lang = "en" }
            }

            Column {
                id: body
                x: 28; y: 26
                width: parent.width - 56
                spacing: 20

                Column {
                    width: parent.width
                    spacing: 6
                    GalaxyIcon {
                        // Turns while it greets you, then rests; touching it sets it going again
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 104; height: 104
                        c1: win.bar.accentColor; c2: win.bar.accent2Color
                        lively: greet.running || galHover.hovered
                        HoverHandler { id: galHover }
                        Timer { id: greet; interval: 7000; running: win.ready }
                    }
                    Text {
                        font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; text: texts.title; color: Theme.c("#FFFFFF")
                        font.pixelSize: Theme.fsDisplay + 8; font.weight: Font.Bold
                    }
                    Text { font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; text: texts.sub; color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText + 1 }
                }

                Row {
                    id: cards
                    width: parent.width
                    spacing: 14
                    Repeater {
                        model: texts.groups
                        KeyCard { width: (cards.width - 28) / 3; bar: win.bar; txt: texts }
                    }
                }

                Text {
                    font.family: Theme.fontText
                    width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                    text: texts.hint; color: Theme.c("#9FB0C4"); font.pixelSize: Theme.fsText
                }

                Item {
                    width: parent.width; height: 36
                    Rectangle { y: -10; width: parent.width; height: 1; color: Theme.c("#14FFFFFF") }
                    MouseArea {
                        id: tick
                        width: tickRow.implicitWidth + 12; height: parent.height
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: Prefs.o.welcome = !Prefs.o.welcome
                        Row {
                            id: tickRow
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            Rectangle {
                                width: 20; height: 20; radius: 6
                                anchors.verticalCenter: parent.verticalCenter
                                color: Prefs.o.welcome ? win.bar.alphaColor(win.bar.accentColor, 0.55) : (tick.containsMouse ? Theme.c("#2AFFFFFF") : Theme.c("#16FFFFFF"))
                                border.width: 1; border.color: Prefs.o.welcome ? win.bar.accentColor : Theme.c("#44FFFFFF")
                                Behavior on color { ColorAnimation { duration: Theme.ms(140) } }
                                Text {
                                    anchors.centerIn: parent; text: "󰄬"; color: Theme.c("#FFFFFF"); font.family: Theme.fontMono; font.pixelSize: 15
                                    scale: Prefs.o.welcome ? 1 : 0
                                    Behavior on scale { NumberAnimation { duration: Theme.ms(180); easing.type: Easing.OutBack } }
                                }
                            }
                            Text {
                                font.family: Theme.fontText; anchors.verticalCenter: parent.verticalCenter; text: texts.always
                                color: tick.containsMouse ? Theme.c("#FFFFFF") : Theme.c("#DCE6F2"); font.pixelSize: Theme.fsText
                            }
                        }
                    }
                    PillButton {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; bar: win.bar; main: true; height: 34
                        text: "   " + texts.start + "   "
                        onClicked: win.closeRequested()
                    }
                }
            }
        }
    }
}
