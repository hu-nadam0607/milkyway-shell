import QtQuick
import qs.core

// Password field; shakes when the answer is no
Rectangle {
    id: pwBox
    property var view
    function focusInput() { pw.forceActiveFocus(); }
    property real shake: 0
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.horizontalCenterOffset: shake
    width: Math.min(330, pwBox.view.midW - 20); height: 52; radius: 26
    color: Theme.glassColor
    border.width: 2
    border.color: pwBox.view.auth.message !== "" ? Theme.c("#FF6B7A") : (pw.activeFocus ? pwBox.view.accent : Theme.c("#33FFFFFF"))

    TextInput {
        font.family: Theme.fontText
        id: pw
        anchors.left: parent.left; anchors.leftMargin: 22
        anchors.right: goBtn.left; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        focus: true
        clip: true
        echoMode: TextInput.Password
        passwordCharacter: "●"
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        enabled: !pwBox.view.auth.busy && !pwBox.view.leaving
        color: Theme.c("#FFFFFF")
        font.pixelSize: Theme.fsText
        selectionColor: pwBox.view.accent
        Component.onCompleted: forceActiveFocus()
        onEnabledChanged: if (enabled) forceActiveFocus()
        onTextEdited: pwBox.view.auth.message = ""
        onAccepted: pwBox.view.auth.submit(text)
        Keys.onEscapePressed: text = ""
    }
    Text {
        font.family: Theme.fontText
        readonly property string trouble: pwBox.view.auth.message        // stands in the emptied field until the next key
        anchors.left: pw.left; anchors.right: pw.right
        anchors.verticalCenter: parent.verticalCenter
        visible: pw.text === ""
        text: pwBox.view.auth.busy ? Tr.t("Checking…") : (trouble || Tr.t("Password"))
        color: trouble !== "" ? Theme.c("#FF8C98") : Theme.c("#8FA2B8")
        font.pixelSize: Theme.fsText; font.weight: trouble !== "" ? Font.Medium : Font.Normal
        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10; elide: Text.ElideRight
    }
    Rectangle {
        id: goBtn
        anchors.right: parent.right; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36; radius: 18
        color: pwBox.view.tint(pwBox.view.accent, pw.text === "" ? 0.25 : 0.85)
        Text { anchors.centerIn: parent; text: pwBox.view.auth.busy ? "󰔟" : "󰁔"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL; color: Theme.c("#FFFFFF") }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { pwBox.view.auth.submit(pw.text); pw.forceActiveFocus(); } }
    }
    SequentialAnimation {
        id: shakeAnim
        loops: 2
        NumberAnimation { target: pwBox; property: "shake"; to: 9; duration: 45 }
        NumberAnimation { target: pwBox; property: "shake"; to: -9; duration: 90 }
        NumberAnimation { target: pwBox; property: "shake"; to: 0; duration: 45 }
    }
    Connections {
        target: pwBox.view.auth
        function onFailed() { pw.text = ""; shakeAnim.restart(); }
    }
}
