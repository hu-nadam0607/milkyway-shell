import QtQuick
import qs.core

// A line to type a search into
Rectangle {
    id: sf
    property var bar
    property string hint: ""
    property alias text: input.text
    readonly property alias input: input
    signal accepted()
    signal edited()
    function grab() { input.forceActiveFocus(); }
    height: 34; radius: 10
    color: Theme.c("#33000000")
    border.width: 1; border.color: input.activeFocus ? bar.alphaColor(bar.accentColor, 0.7) : Theme.c("#2AFFFFFF")
    Text { font.family: Theme.fontText; visible: input.text === ""; x: 12; anchors.verticalCenter: parent.verticalCenter; text: sf.hint; color: Theme.c("#7F93A9"); font.pixelSize: Theme.fsText }
    TextInput {
        id: input
        font.family: Theme.fontText
        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter; clip: true
        color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText
        onTextChanged: sf.edited()
        onAccepted: sf.accepted()
    }
}
