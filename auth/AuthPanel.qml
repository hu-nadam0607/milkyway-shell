import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core

// The password question, unfolding from the middle of the bar over a dimmed desktop.
// Clicking beside it does nothing: it goes away with an answer, or with Esc.
PanelWindow {
    id: win
    required property var bar
    property var flow: null
    property bool open: false
    property bool caps: false
    signal gone()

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
        function onAuthenticationFailed() { win.busy = false; win.noteBad = true; win.note = Tr.t("Hibás jelszó"); field.refuse(); }
        function onSupplementaryMessageChanged() {
            if (!win.flow || !win.flow.supplementaryMessage) return;
            win.noteBad = win.flow.supplementaryIsError;
            win.note = win.flow.supplementaryMessage;
        }
    }

    property bool ready: false
    Timer { interval: 60; running: true; onTriggered: { win.ready = true; field.grab(); } }      // start moving once the window is there
    readonly property bool shown: open && ready
    readonly property real targetW: 460
    readonly property real targetH: body.implicitHeight + 44
    Morph { id: openM; to: win.shown ? 1 : 0; response: to > 0 ? 0.48 : 0.34; damping: to > 0 ? 0.84 : 1.0 }
    Morph { id: wideM; to: win.shown ? 1 : 0; response: to > 0 ? 0.38 : 0.40; damping: to > 0 ? 0.90 : 1.0 }
    readonly property real p: Math.max(0, openM.value)
    readonly property real dw: 150 + (targetW - 150) * Math.max(0, wideM.value)
    readonly property real dh: targetH * p
    onPChanged: if (p === 0 && !open) win.gone()
    onOpenChanged: if (!open && p === 0) win.gone()

    screen: bar.screen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "milkyway-auth"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { width: win.open ? win.width : 0; height: win.open ? win.height : 0 }

    Rectangle { anchors.fill: parent; anchors.topMargin: win.bar.barH; color: "#000000"; opacity: 0.45 * Math.min(1, win.p) }
    MouseArea { anchors.fill: parent; onClicked: field.grab() }

    MorphSurface {
        anchors.fill: parent
        bar: win.bar
        edgeTop: win.bar.barH
        box: Qt.rect((win.width - win.dw) / 2, -300, win.dw, 300 + win.bar.barH + win.dh)
        fillet: Math.min(22, win.dh * 0.5)
        corner: Math.min(24, win.dh * 0.45)
        amount: Math.min(1, Math.max(0, (win.dh - 0.5) / 20))
    }

    FocusScope {
        x: (win.width - win.dw) / 2; y: win.bar.barH
        width: win.dw; height: win.dh
        clip: true
        focus: true
        Keys.onEscapePressed: win.cancel()

        Column {
            id: body
            x: (win.dw - win.targetW) / 2 + 24; y: 22
            width: win.targetW - 48
            spacing: 14
            opacity: Math.max(0, Math.min(1, (win.p - 0.3) / 0.6))

            Row {
                width: parent.width
                spacing: 14
                Rectangle {
                    id: planet
                    width: 46; height: 46; radius: 23
                    color: win.bar.alphaColor(win.bar.accentColor, 0.28)
                    border.width: 1; border.color: win.bar.alphaColor(win.bar.accentColor, 0.9)
                    Text { anchors.centerIn: parent; text: "󰒃"; font.family: Theme.fontMono; font.pixelSize: 24; color: Theme.c("#FFFFFF") }
                }
                Column {
                    width: parent.width - planet.width - 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Text { font.family: Theme.fontText; text: Tr.t("Rendszergazdai jog kell"); color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText + 2; font.weight: Font.Bold }
                    Text { font.family: Theme.fontText; width: parent.width; text: win.message; color: Theme.c("#DCE7F4"); font.pixelSize: Theme.fsText; wrapMode: Text.Wrap; maximumLineCount: 5; elide: Text.ElideRight; textFormat: Text.PlainText }
                }
            }

            AuthField { id: field; width: parent.width; bar: win.bar; busy: win.busy; visibleText: win.flow !== null && win.flow.responseVisible; bad: win.noteBad && win.note !== ""; onAccepted: text => win.submit(text); onEdited: win.note = "" }

            Text {
                font.family: Theme.fontText
                visible: text !== ""
                width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText
                text: win.note !== "" ? win.note : (win.caps ? Tr.t("A Caps Lock be van kapcsolva") : "")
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
                    Text { font.family: Theme.fontText; width: parent.width; elide: Text.ElideMiddle; text: win.action; color: Theme.c("#7E91A8"); font.pixelSize: Theme.fsText - 2; textFormat: Text.PlainText }
                }
                Row {
                    id: buttons
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    PillButton { bar: win.bar; text: Tr.t("Mégse"); onClicked: win.cancel() }
                    PillButton { bar: win.bar; main: true; text: win.busy ? Tr.t("Ellenőrzés…") : Tr.t("Engedélyezés"); onClicked: field.send() }
                }
            }
        }
    }
}
