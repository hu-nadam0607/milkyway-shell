import QtQuick
import qs.components
import qs.core

// A Bluetooth request: comparing or typing a code, accepting a file, transfer progress
Column {
    id: bp
    property var bar
    readonly property var a: bar.bt
    readonly property var q: a.ask
    readonly property bool focusWanted: a.needsText
    visible: q !== null || a.show !== null || a.transfer !== null
    spacing: 8
    function grab() { if (a.needsText) input.forceActiveFocus(); }
    onFocusWantedChanged: { input.text = ""; if (focusWanted) Qt.callLater(grab); }

    Rectangle {
        visible: bp.q !== null || bp.a.show !== null
        width: parent.width
        height: body.implicitHeight + 24
        radius: 12
        color: bp.bar.alphaColor(bp.bar.accentColor, 0.12)
        border.width: 1
        border.color: bp.bar.alphaColor(bp.bar.accentColor, 0.6)
        Column {
            id: body
            x: 12; y: 12; width: parent.width - 24
            spacing: 10
            Text {
                font.family: Theme.fontText
                width: parent.width; wrapMode: Text.Wrap
                color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold; textFormat: Text.PlainText
                text: {
                    const q = bp.q, s = bp.a.show;
                    if (q === null) return s === null ? "" : Tr.t("Type this code on: ") + s.device;
                    return q.kind === "confirm" ? Tr.t("Is this code also shown on: ") + q.device + "?"
                        : q.kind === "authorize" ? Tr.t("Allow this device to connect: ") + q.device + "?"
                        : q.kind === "file" ? q.device + Tr.t(" is sending a file: ") + q.file + (q.size > 0 ? " (" + (q.size / 1048576).toFixed(1) + " MB)" : "")
                        : Tr.t("Enter the code requested by: ") + q.device;
                }
            }
            Text {
                visible: text !== ""
                anchors.horizontalCenter: parent.horizontalCenter
                text: { const c = bp.q !== null ? (bp.q.code || "") : (bp.a.show !== null ? bp.a.show.code : ""); return c.length === 6 ? c.slice(0, 3) + " " + c.slice(3) : c; }
                color: bp.bar.accent2Color; font.family: Theme.fontMono; font.pixelSize: Theme.fsDisplay; font.weight: Font.Bold; font.letterSpacing: 3
            }
            Rectangle {
                visible: bp.a.needsText
                width: parent.width; height: 32; radius: 8
                color: Theme.c("#33000000"); border.width: 1; border.color: Theme.c("#33FFFFFF")
                TextInput {
                    font.family: Theme.fontText
                    id: input
                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText
                    maximumLength: bp.q !== null && bp.q.kind === "passkey" ? 6 : 16
                    onAccepted: if (text !== "") bp.a.reply(true, text)
                    Keys.onEscapePressed: event => { event.accepted = true; bp.a.reply(false); }
                }
            }
            Row {
                visible: bp.q !== null
                anchors.right: parent.right
                spacing: 8
                PillButton { bar: bp.bar; text: bp.q !== null && bp.q.kind === "confirm" ? Tr.t("No match") : Tr.t("Decline"); onClicked: bp.a.reply(false) }
                PillButton {
                    bar: bp.bar; main: true
                    text: bp.q === null ? "" : (bp.q.kind === "file" ? Tr.t("Accept") : (bp.q.kind === "confirm" ? Tr.t("It matches") : (bp.q.kind === "authorize" ? Tr.t("Allow") : Tr.t("Pair"))))
                    onClicked: if (!bp.a.needsText || input.text !== "") bp.a.reply(true, input.text)
                }
            }
        }
    }
    Item {
        visible: bp.a.transfer !== null
        width: parent.width; height: 32
        Text {
            font.family: Theme.fontText; textFormat: Text.PlainText; width: parent.width - 50
            text: bp.a.transfer ? (bp.a.transfer.way === "in" ? "↓ " : "↑ ") + bp.a.transfer.name : ""; color: Theme.c("#EAF2FB")
            font.pixelSize: Theme.fsText; elide: Text.ElideMiddle
        }
        Text {
            font.family: Theme.fontText; anchors.right: parent.right; text: bp.a.transfer ? Math.round(bp.a.transfer.ratio * 100) + "%" : ""
            color: bp.bar.accent2Color; font.pixelSize: Theme.fsText
        }
        Rectangle { y: 25; width: parent.width; height: 2; radius: 1; color: Theme.c("#26FFFFFF") }
        Rectangle { y: 24; width: parent.width * (bp.a.transfer ? bp.a.transfer.ratio : 0); height: 4; radius: 2; color: bp.bar.accent2Color }
    }
    PillButton { visible: bp.a.transfer !== null; anchors.right: parent.right; bar: bp.bar; text: Tr.t("Cancel"); onClicked: bp.a.cancel() }
}
