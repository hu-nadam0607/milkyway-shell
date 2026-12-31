import QtQuick
import Quickshell.Wayland
import qs.components
import qs.core

// The password question, unfolding from the middle of the bar over a dimmed desktop.
// Clicking beside it does nothing: it goes away with an answer, or with Esc.
DropCard {
    id: win
    property var flow: null
    property bool caps: false
    WlrLayershell.namespace: "milkyway-auth"
    onAppeared: field.grab()
    onBeside: field.grab()
    onDismissed: win.cancel()

    // The flow is gone as soon as it's settled, but its words are still needed while the panel folds up
    property string message: ""
    property string who: ""
    property string action: ""
    property string note: ""
    property bool noteBad: false
    property bool busy: false
    onFlowChanged: take()
    Component.onCompleted: take()
    function take() {
        if (!win.flow) return;
        win.message = win.flow.message;
        win.action = win.flow.actionId;
        win.note = "";
        win.busy = false;
        win.identity();
        field.clear();
    }
    function identity() { const i = win.flow ? win.flow.selectedIdentity : null; if (i) win.who = i.displayName || i.string || ""; }
    function nextIdentity() {
        const all = win.flow.identities;
        let at = 0;
        for (let n = 0; n < all.length; n++) if (all[n] === win.flow.selectedIdentity) at = n;
        win.flow.selectedIdentity = all[(at + 1) % all.length];
        field.clear();
    }
    function submit(text) {
        if (!win.flow || !win.flow.isResponseRequired || win.busy) return;
        win.busy = true;
        win.note = "";
        win.flow.submit(text);
        field.clear();
    }
    function cancel() { if (win.flow && !win.flow.isCompleted) win.flow.cancelAuthenticationRequest(); }
    Connections {
        target: win.flow
        ignoreUnknownSignals: true
        function onSelectedIdentityChanged() { win.identity(); }
        function onIsResponseRequiredChanged() { if (win.flow && win.flow.isResponseRequired) { win.busy = false; field.grab(); } }
        function onAuthenticationFailed() { win.busy = false; win.noteBad = true; win.note = Tr.t("Wrong password"); field.refuse(); }
        function onSupplementaryMessageChanged() {
            if (!win.flow || !win.flow.supplementaryMessage) return;
            win.noteBad = win.flow.supplementaryIsError;
            win.note = win.flow.supplementaryMessage;
        }
    }

    DropCardHead { bar: win.bar; icon: "󰒃"; title: Tr.t("Administrator rights needed"); text: win.message }
    AuthField {
        id: field; width: parent.width; bar: win.bar; busy: win.busy; visibleText: win.flow !== null && win.flow.responseVisible
        bad: win.noteBad && win.note !== ""
        onAccepted: text => win.submit(text)
        onEdited: win.note = ""
    }

    Text {
        font.family: Theme.fontText
        visible: text !== ""
        width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText
        text: win.note !== "" ? win.note : (win.caps ? Tr.t("Caps Lock is on") : "")
        color: win.note !== "" && !win.noteBad ? Theme.c("#C6D3E2") : (win.note !== "" ? Theme.c("#FF6B7A") : Theme.c("#FFD166"))
        font.pixelSize: Theme.fsText
    }

    Item {
        width: parent.width; height: 30
        Column {
            anchors.left: parent.left; anchors.right: buttons.left; anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            Text {
                readonly property bool several: win.flow !== null && win.flow.identities.length > 1
                font.family: Theme.fontText
                width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                text: win.who + (several ? "  󰁔" : "")
                color: several && whoMa.containsMouse ? win.bar.accentColor : Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText
                MouseArea { id: whoMa; anchors.fill: parent; enabled: parent.several; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.nextIdentity() }
            }
            Text {
                font.family: Theme.fontText; width: parent.width; elide: Text.ElideMiddle; text: win.action; color: Theme.c("#7E91A8")
                font.pixelSize: Theme.fsText - 2; textFormat: Text.PlainText
            }
        }
        Row {
            id: buttons
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            PillButton { bar: win.bar; text: Tr.t("Cancel"); onClicked: win.cancel() }
            PillButton { bar: win.bar; main: true; text: win.busy ? Tr.t("Checking…") : Tr.t("Allow"); onClicked: field.send() }
        }
    }
}
