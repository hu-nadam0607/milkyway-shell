import QtQuick
import qs.core

// Password line of the administrator question; shakes when the answer is no. The text is dropped as soon as it's sent.
Rectangle {
    id: af
    property var bar
    property bool busy: false
    property bool bad: false
    property bool visibleText: false     // some questions aren't secrets
    signal accepted(string text)
    signal edited()
    function grab() { input.forceActiveFocus(); }
    function clear() { input.text = ""; }
    function send() { af.accepted(input.text); }
    function refuse() { af.clear(); shakeAnim.restart(); af.grab(); }

    height: 42; radius: 12
    color: Theme.c("#26000000")
    border.width: 1
    border.color: bad ? Theme.c("#FF6B7A") : (input.activeFocus ? bar.accentColor : Theme.c("#33FFFFFF"))
    Behavior on border.color { ColorAnimation { duration: Theme.ms(140) } }
    transform: Translate { id: shake }

    TextInput {
        id: input
        font.family: Theme.fontText; font.pixelSize: Theme.fsText
        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
        verticalAlignment: TextInput.AlignVCenter
        focus: true; clip: true
        readOnly: af.busy
        echoMode: af.visibleText ? TextInput.Normal : TextInput.Password
        passwordCharacter: "●"
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        color: Theme.c("#FFFFFF"); selectionColor: af.bar.accentColor
        onTextEdited: af.edited()
        onAccepted: af.send()
    }
    Text {
        font.family: Theme.fontText
        anchors.left: input.left; anchors.verticalCenter: parent.verticalCenter
        visible: input.text === ""
        text: af.busy ? Tr.t("Ellenőrzés…") : Tr.t("Jelszó")
        color: Theme.c("#8FA2B8"); font.pixelSize: Theme.fsText
    }
    SequentialAnimation {
        id: shakeAnim
        loops: 2
        NumberAnimation { target: shake; property: "x"; to: 9; duration: Theme.ms(45) }
        NumberAnimation { target: shake; property: "x"; to: -9; duration: Theme.ms(90) }
        NumberAnimation { target: shake; property: "x"; to: 0; duration: Theme.ms(45) }
    }
}
