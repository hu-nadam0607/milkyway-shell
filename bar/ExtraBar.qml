import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core
import qs.frame

// The bar of the other screens: their own workspaces, the clock and the title of their window.
// Frame and glass ask it the same things as TopBar, so it answers to the same names; what isn't tied to a screen comes from there.
PanelWindow {
    id: xb
    required property var main
    required property var niri
    property var pics
    readonly property bool plain: true
    readonly property bool alive: true           // comes and goes with its screen anyway
    readonly property var self: xb

    readonly property real scrW: screen ? screen.width : 1920
    readonly property real scrH: screen ? screen.height : 1080
    readonly property int barH: main.barH
    readonly property int frameW: main.frameW
    readonly property real innerR: main.innerR
    readonly property int shadowReach: main.shadowReach
    readonly property real frameBorderW: main.frameBorderW
    readonly property real frameBorderHalf: main.frameBorderHalf
    readonly property color frameColor: main.frameColor
    readonly property string frameFillCss: main.frameFillCss
    readonly property color frameBorderColor: main.frameBorderColor
    readonly property string frameBorderCss: main.frameBorderCss
    readonly property color accentColor: main.accentColor
    readonly property color accent2Color: main.accent2Color
    function cssRgba(c, a) { return main.cssRgba(c, a); }
    function alphaColor(c, a) { return main.alphaColor(c, a); }

    // Tabs and panels belong to the main screen; the frame only wants to know that there are none
    readonly property bool notifPanelShown: false
    readonly property bool quickPanelShown: false
    readonly property bool wallpapersShown: false
    readonly property int notifCount: 0
    readonly property bool gameMode: false
    readonly property real notifTabOut: main.notifTabOut
    readonly property real notifTabH: main.notifTabH
    readonly property real tabReach: main.tabReach

    readonly property string output: screen ? screen.name : ""
    readonly property var workspaces: niri.workspaces.filter(w => w.output === output)
    signal workspaceClicked(int idx)
    onWorkspaceClicked: idx => niri.focusWorkspace(idx, output)

    property real wsPulse: 0
    property int lastWs: -1
    onWorkspacesChanged: {
        const cur = workspaces.find(w => w.is_active);
        if (!cur || cur.id === lastWs) return;
        if (lastWs !== -1 && Prefs.o.wsPulse && !Theme.lean) pulse.restart();
        lastWs = cur.id;
    }
    SequentialAnimation {
        id: pulse
        NumberAnimation { target: xb; property: "wsPulse"; from: 0; to: 1; duration: Theme.ms(90); easing.type: Easing.OutQuad }
        NumberAnimation { target: xb; property: "wsPulse"; from: 1; to: 0; duration: Theme.ms(420); easing.type: Easing.OutCubic }
    }

    onFrameColorChanged: repaintFrame()
    onAccentColorChanged: repaintFrame()
    onAccent2ColorChanged: repaintFrame()
    onWsPulseChanged: background.repaint()
    onWidthChanged: background.repaint()
    function repaintFrame() { background.repaint(); leftSide.repaint(); rightSide.repaint(); }

    anchors { top: true; left: true; right: true }
    implicitHeight: barH
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "milkyway-topbar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    GlassSlot { index: 0; pics: xb.pics; screenW: xb.scrW; screenH: xb.scrH }
    GlassSlot { index: 1; pics: xb.pics; screenW: xb.scrW; screenH: xb.scrH }
    BarBackground { id: background; anchors.fill: parent; bar: xb.self }

    Capsule {
        id: spaces
        x: 16 - inset
        anchors.verticalCenter: parent.verticalCenter
        visible: Prefs.o.barWs
        bar: xb.self
        shown: Prefs.o.capLeft
        WorkspaceRow { bar: xb.self; anchors.verticalCenter: parent ? parent.verticalCenter : undefined }
    }
    CapsuleGlass {
        anchors.centerIn: parent
        bar: xb.self
        pulse: xb.wsPulse
        height: 28; width: Math.max(108, row.implicitWidth + 32)
        Behavior on width { NumberAnimation { duration: Theme.ms(300); easing.type: Easing.OutCubic } }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8
            Text { font.family: Theme.fontText; text: "✦"; color: xb.accentColor; font.pixelSize: Theme.fsText }
            Text { font.family: Theme.fontText; font.features: Theme.tnum; text: xb.main.currentTime; color: Theme.c("#E6F4FF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
            Text { font.family: Theme.fontText; visible: title.text !== ""; text: "•"; color: Theme.textMuted; font.pixelSize: Theme.fsText }
            Text {
                id: title
                font.family: Theme.fontText; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold; textFormat: Text.PlainText
                visible: text !== ""
                text: { const t = Prefs.o.barTitle ? (xb.niri.titles[xb.output] || "") : ""; return t.length > 30 ? t.substring(0, 30) + "…" : t; }
                // On a narrow screen it ends before the workspaces
                width: Math.min(implicitWidth, Math.max(0, xb.width - 2 * (spaces.visible ? spaces.x + spaces.width + 12 : 20) - 32 - x))
                elide: Text.ElideRight
                color: Theme.textPrimary
            }
        }
    }

    FrameSide { id: leftSide; bar: xb.self }
    FrameSide { id: rightSide; bar: xb.self; right: true }
    FrameBottom { bar: xb.self }
}
