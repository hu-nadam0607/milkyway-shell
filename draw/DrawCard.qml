import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core

// Draws on a screenshot: arrow, box, highlight, and a solid cover for what nobody should read. Saving makes a new file, the screenshot
// itself is never touched. The picture is only in memory while the card is open.
DropCard {
    id: win
    property string file: ""
    signal done()
    signal saved(string file)
    signal failed()

    readonly property var tools: [
        { k: "arrow", icon: "󰁜", name: Tr.t("Arrow") }, { k: "box", icon: "󰝣", name: Tr.t("Box") },
        { k: "mark", icon: "󰙒", name: Tr.t("Highlight") }, { k: "cover", icon: "󰝤", name: Tr.t("Cover up") }
    ]
    readonly property var inks: ["#FF4D5E", "#FF9F43", "#FFD93D", "#3DDC84", "#4DA3FF", "#B57BFF", "#FFFFFF", "#101014"]
    property string tool: "arrow"
    property var ink: ({ arrow: "#FF4D5E", box: "#FF4D5E", mark: "#FFD93D", cover: "#101014" })       // each tool keeps its own
    property var marks: []
    property var undone: []
    property bool warned: false          // Esc was pressed with something drawn
    property bool saving: false

    readonly property real picW: Math.max(1, pic.implicitWidth)
    readonly property real picH: Math.max(1, pic.implicitHeight)
    // As large as there is room for; a small one is enlarged, so that it can be drawn on
    readonly property real fit: Math.min((bar.scrW * 0.9 - 48) / picW, (bar.scrH - bar.barH - 150) / picH, Math.max(1, Math.min(4, 560 / picW)))
    readonly property real thick: Math.max(4, Math.round(Math.hypot(picW, picH) / 420))
    targetW: Math.max(780, Math.round(picW * fit) + 48)
    WlrLayershell.namespace: "milkyway-draw"
    onAppeared: keys.forceActiveFocus()
    onDismissed: leave()
    onBeside: if (marks.length === 0) done()
    onConfirmed: save()

    function leave() { if (win.marks.length === 0 || win.warned) win.done(); else win.warned = true; }
    function add(m) { win.marks = win.marks.concat([m]); win.undone = []; win.warned = false; }
    function undo() { if (!win.marks.length) return; win.undone = win.undone.concat(win.marks.slice(-1)); win.marks = win.marks.slice(0, -1); win.warned = false; }
    function redo() { if (!win.undone.length) return; win.marks = win.marks.concat(win.undone.slice(-1)); win.undone = win.undone.slice(0, -1); }
    function dye(c) { const all = Object.assign({}, win.ink); all[win.tool] = c; win.ink = all; }
    function save() {
        if (win.saving || win.marks.length === 0) return;
        win.saving = true;
        const to = win.file.replace(/\.[^.\/]*$/, "") + "_" + Tr.t("drawn") + Qt.formatTime(new Date(), "_HH-mm-ss") + ".png";
        // In the pixels of the picture, however large it is shown. Qt multiplies with the scale of the screen, so that is taken out first.
        const grabbed = paper.grabToImage(r => {
            if (!r.saveToFile(to)) { win.saving = false; win.failed(); return; }
            Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", to]);
            win.done();              // first, so that the island is free for the message
            win.saved(to);
        }, Qt.size(Math.round(win.picW / win.devicePixelRatio), Math.round(win.picH / win.devicePixelRatio)));
        if (!grabbed) { win.saving = false; win.failed(); }
    }

    Item {
        id: keys
        width: parent.width; height: 46
        focus: true
        Keys.onPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier;
            if (ctrl && (e.key === Qt.Key_Y || (e.key === Qt.Key_Z && e.modifiers & Qt.ShiftModifier))) win.redo();
            else if (ctrl && e.key === Qt.Key_Z) win.undo();
            else if (ctrl && e.key === Qt.Key_S) win.save();
            else if (!ctrl && e.key >= Qt.Key_1 && e.key <= Qt.Key_4) win.tool = win.tools[e.key - Qt.Key_1].k;
            else return;
            e.accepted = true;
        }

        component Knob: Rectangle {
            id: kn
            property string icon: ""
            property bool on: false
            signal clicked()
            width: 38; height: 38; radius: 11
            opacity: enabled ? 1 : 0.35
            color: on ? win.bar.alphaColor(win.bar.accentColor, 0.32) : (over.containsMouse ? Theme.c("#2AFFFFFF") : Theme.c("#12FFFFFF"))
            border.width: 1; border.color: on ? win.bar.alphaColor(win.bar.accentColor, 0.8) : Theme.c("#1AFFFFFF")
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: kn.icon; color: kn.on ? Theme.c("#FFFFFF") : Theme.c("#C4D0DC") }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: kn.clicked() }
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Repeater {
                model: win.tools
                Knob { required property var modelData; icon: modelData.icon; on: win.tool === modelData.k; onClicked: win.tool = modelData.k }
            }
            Item { width: 8; height: 1 }
            Repeater {
                model: win.inks
                Item {
                    id: pot
                    required property string modelData
                    readonly property bool on: win.ink[win.tool] === modelData
                    width: 26; height: 38
                    Rectangle {
                        anchors.centerIn: parent
                        width: pot.on ? 26 : 20; height: width; radius: width / 2
                        color: "transparent"; border.width: pot.on ? 2 : 0; border.color: win.bar.accentColor
                        Behavior on width { NumberAnimation { duration: Theme.ms(110) } }
                        Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: pot.modelData; border.width: 1; border.color: Theme.c("#40FFFFFF") }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.dye(pot.modelData) }
                }
            }
            Item { width: 8; height: 1 }
            Knob { icon: "󰕌"; enabled: win.marks.length > 0; onClicked: win.undo() }
            Knob { icon: "󰑎"; enabled: win.undone.length > 0; onClicked: win.redo() }
        }
        Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            PillButton { bar: win.bar; text: Tr.t("Cancel"); onClicked: win.done() }
            PillButton { bar: win.bar; main: true; opacity: enabled ? 1 : 0.4; enabled: win.marks.length > 0 && !win.saving; text: Tr.t("Save"); onClicked: win.save() }
        }
    }

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: win.picW * win.fit; height: win.picH * win.fit
        Item {
            id: paper
            width: win.picW; height: win.picH
            scale: win.fit; transformOrigin: Item.TopLeft
            clip: true
            Image {
                id: pic
                source: win.file === "" ? "" : Theme.fileUrl(win.file)
                cache: false
                mipmap: win.fit < 1
                smooth: win.fit <= 1
                onStatusChanged: if (status === Image.Error) Qt.callLater(() => { win.done(); win.failed(); })
            }
            Repeater {
                model: win.marks
                Mark {
                    required property var modelData
                    kind: modelData.kind; ink: modelData.ink; thick: win.thick
                    x1: modelData.x1; y1: modelData.y1; x2: modelData.x2; y2: modelData.y2
                }
            }
            Mark {
                id: now
                visible: pen.pressed && pen.moved
                kind: win.tool; ink: win.ink[win.tool]; thick: win.thick
            }
        }
        Rectangle { anchors.fill: parent; anchors.margins: -1; color: "transparent"; border.width: 1; border.color: Theme.c("#33FFFFFF") }
        MouseArea {
            id: pen
            anchors.fill: parent
            enabled: !win.saving
            cursorShape: Qt.CrossCursor
            property bool moved: false
            function px(v, most) { return Math.max(0, Math.min(most, v / win.fit)); }
            onPressed: m => { moved = false; now.x1 = now.x2 = px(m.x, win.picW); now.y1 = now.y2 = px(m.y, win.picH); }
            onPositionChanged: m => { now.x2 = px(m.x, win.picW); now.y2 = px(m.y, win.picH); if (Math.hypot(now.x2 - now.x1, now.y2 - now.y1) * win.fit > 5) moved = true; }
            onReleased: if (moved) win.add({ kind: now.kind, ink: String(now.ink), x1: now.x1, y1: now.y1, x2: now.x2, y2: now.y2 })
        }
    }
    Text {
        width: parent.width; horizontalAlignment: Text.AlignHCenter
        font.family: Theme.fontText; font.pixelSize: Theme.fsText; color: win.warned ? win.bar.accentColor : Theme.c("#9FB2C6")
        text: win.warned ? Tr.t("Esc once more throws the drawing away")
            : win.tools.find(t => t.k === win.tool).name + "  •  " + Tr.t("1-4: tool, Ctrl+Z: undo, Enter: save as a new picture")
        elide: Text.ElideRight
    }
}
