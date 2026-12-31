import QtQuick
import qs.components
import qs.core

// Connection form for password (psk), hidden and enterprise (eap) networks, and for VPN passwords
Rectangle {
    id: nf
    property var bar
    property var form: null          // { mode, ssid, uuid }
    readonly property string mode: form ? form.mode : ""
    signal submit(var payload)
    signal cancel()
    visible: form !== null
    height: col.implicitHeight + 24
    radius: 12
    color: Theme.c("#18FFFFFF")
    border.width: 1
    border.color: bar.alphaColor(bar.accentColor, 0.6)
    onFormChanged: { fSsid.text = ""; fUser.text = ""; fPw.text = ""; fDom.text = ""; ttls = false; reveal = false; if (form) Qt.callLater(focusFirst); }
    property bool ttls: false
    property bool reveal: false
    function focusFirst() { (mode === "hidden" ? fSsid : (mode === "eap" ? fUser : fPw)).focusInput(); }
    function send() {
        if (nf.form === null || (mode === "hidden" && fSsid.text === "") || (mode !== "hidden" && fPw.text === "") || (mode === "eap" && fUser.text === "")) return;
        nf.submit({ mode: mode, ssid: mode === "hidden" ? fSsid.text : (form.ssid || ""), uuid: form.uuid || "", user: fUser.text, pw: fPw.text, domain: fDom.text.trim(), ttls: ttls, hidden: mode === "hidden" || Boolean(form.hidden) });
    }
    component Field: Rectangle {
        id: fd
        property alias text: ti.text
        property string hint: ""
        property bool secret: false
        function focusInput() { ti.forceActiveFocus(); }
        width: col.width; height: 32; radius: 8
        color: Theme.c("#33000000"); border.width: 1; border.color: ti.activeFocus ? nf.bar.alphaColor(nf.bar.accentColor, 0.7) : Theme.c("#2AFFFFFF")
        Text { font.family: Theme.fontText; visible: ti.text === ""; x: 10; anchors.verticalCenter: parent.verticalCenter; text: fd.hint; color: Theme.c("#7F93A9"); font.pixelSize: Theme.fsText }
        TextInput {
            font.family: Theme.fontText
            id: ti
            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter; clip: true
            color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText
            echoMode: fd.secret && !nf.reveal ? TextInput.Password : TextInput.Normal
            onAccepted: nf.send()
            Keys.onEscapePressed: event => { event.accepted = true; nf.cancel(); }
            Keys.onTabPressed: { const f = [fSsid, fUser, fPw, fDom].filter(x => x.visible); f[(f.indexOf(fd) + 1) % f.length].focusInput(); }
        }
    }
    Column {
        id: col
        x: 12; y: 12; width: parent.width - 24
        spacing: 8
        Text {
            font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight
            text: nf.mode === "hidden" ? Tr.t("Hidden network") : (nf.form ? nf.form.ssid || "" : ""); color: Theme.c("#FFFFFF")
            font.pixelSize: Theme.fsText; font.weight: Font.DemiBold; textFormat: Text.PlainText
        }
        Field { id: fSsid; visible: nf.mode === "hidden"; hint: Tr.t("Network name") }
        Field { id: fUser; visible: nf.mode === "eap"; hint: Tr.t("User name") }
        Field { id: fPw; secret: true; hint: nf.mode === "hidden" ? Tr.t("Password (if any)") : Tr.t("Password") }
        Field { id: fDom; visible: nf.mode === "eap"; hint: Tr.t("Server domain, e.g. university.edu") }
        Text {
            font.family: Theme.fontText; visible: nf.mode === "eap" && fDom.text.trim() === ""; width: parent.width; wrapMode: Text.Wrap
            text: Tr.t("Without a domain, the computer does not verify that the network is genuine."); color: Theme.c("#FFD166")
            font.pixelSize: Theme.fsText
        }
        Item {
            width: parent.width; height: 28
            Row {
                spacing: 8
                PillButton { bar: nf.bar; text: nf.reveal ? Tr.t("Hide") : Tr.t("Show"); onClicked: nf.reveal = !nf.reveal }
                PillButton { visible: nf.mode === "eap"; bar: nf.bar; text: nf.ttls ? "TTLS" : "PEAP"; onClicked: nf.ttls = !nf.ttls }
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                PillButton { bar: nf.bar; text: Tr.t("Cancel"); onClicked: nf.cancel() }
                PillButton { bar: nf.bar; main: true; text: Tr.t("Connect"); onClicked: nf.send() }
            }
        }
    }
}
