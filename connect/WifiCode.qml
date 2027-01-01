import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.core

// The network in use as a code for the camera of a phone. It holds the password, so it is only made when asked for, goes away by
// itself, and is never written anywhere; what arrives here are the black squares.
Rectangle {
    id: wc
    property var bar
    property string device: ""
    property string ssid: ""
    property var rows: []               // strings of 0 and 1
    property string note: ""
    readonly property bool shown: rows.length > 0
    property int secs: 0
    function toggle() { if (wc.shown) wc.hide(); else if (!maker.running) { wc.note = ""; maker.running = true; } }
    function hide() { wc.rows = []; wc.note = ""; }
    onDeviceChanged: hide()
    onSsidChanged: hide()

    visible: shown || note !== ""
    height: shown ? 264 : 44
    radius: 14
    color: Theme.c("#10FFFFFF"); border.width: 1; border.color: bar.alphaColor(bar.accentColor, 0.5)

    Process {
        id: maker
        command: ["python3", Quickshell.shellPath("scripts/sys_backend.py"), "wifi-share", wc.device]
        stdout: StdioCollector {
            onStreamFinished: {
                let d = {};
                try { d = JSON.parse(this.text); } catch (e) {}
                if (d.ok) { wc.secs = 45; wc.rows = d.rows; }
                else wc.note = d.error || Tr.t("The code could not be made.");
            }
        }
    }
    Timer { interval: 1000; repeat: true; running: wc.shown; onTriggered: if (--wc.secs <= 0) wc.hide() }

    Text {
        visible: !wc.shown; x: 16; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter
        text: wc.note; color: Theme.c("#FFD166"); font.family: Theme.fontText; font.pixelSize: Theme.fsText; elide: Text.ElideRight; textFormat: Text.PlainText
    }
    // Dark on light in both themes: many cameras can't read it the other way round
    Rectangle {
        id: paper
        visible: wc.shown
        x: 12; y: 12; width: 240; height: 240; radius: 10
        color: "#FFFFFF"
        Canvas {
            anchors.centerIn: parent
            readonly property int n: wc.rows.length
            readonly property int dot: n > 0 ? Math.floor(240 / (n + 8)) : 1        // whole pixels, and the white edge it has to have
            width: n * dot; height: width
            onNChanged: requestPaint()
            onPaint: {
                const c = getContext("2d");
                c.reset();
                c.fillStyle = "#000000";
                for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) if (wc.rows[y][x] === "1") c.fillRect(x * dot, y * dot, dot, dot);
            }
        }
    }
    Column {
        visible: wc.shown
        anchors.left: paper.right; anchors.leftMargin: 20; anchors.right: parent.right; anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        Text { width: parent.width; text: wc.ssid; elide: Text.ElideRight; textFormat: Text.PlainText; color: Theme.c("#FFFFFF"); font.family: Theme.fontText; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
        Text {
            width: parent.width; wrapMode: Text.WordWrap; color: Theme.c("#C2D0E0"); font.family: Theme.fontText; font.pixelSize: Theme.fsText
            text: Tr.t("Point the camera of a phone at it to connect. The password is in it, so mind who can see the screen.")
        }
        Text { text: Tr.f("Goes away in %1 s", wc.secs); color: Theme.c("#9FB2C6"); font.family: Theme.fontText; font.features: Theme.tnum; font.pixelSize: Theme.fsText }
        PillButton { bar: wc.bar; text: Tr.t("Hide"); onClicked: wc.hide() }
    }
}
