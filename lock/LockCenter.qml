import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.core

// Clock, date, portrait and password
Column {
    id: lc
    property var view
    function focusInput() { password.focusInput(); }

    Text {
        font.family: Theme.fontText
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatTime(lc.view.now, "HH:mm")
        color: Theme.c("#FFFFFF")
        font.pixelSize: Math.min(128, lc.view.midW * 0.32)
        font.weight: Font.Bold
        style: Text.Raised; styleColor: Theme.c("#55000000")
    }
    Text {
        font.family: Theme.fontText
        anchors.horizontalCenter: parent.horizontalCenter
        text: Tr.locale.toString(lc.view.now, Tr.t("yyyy. MMMM d., dddd"))
        color: Theme.c("#E2ECF7")
        font.pixelSize: Theme.fsDisplay
        font.weight: Font.Medium
        style: Text.Raised; styleColor: Theme.c("#66000000")
    }

    Item { width: 1; height: 30 }

    ClippingRectangle {
        id: avatar
        property var candidates: ["file://" + Quickshell.env("HOME") + "/.face", "file:///var/lib/AccountsService/icons/" + lc.view.user]
        property int idx: 0
        anchors.horizontalCenter: parent.horizontalCenter
        width: 136; height: 136; radius: 68
        color: lc.view.tint(lc.view.accent, 0.35)
        border.width: 3
        border.color: lc.view.accent
        Text { font.family: Theme.fontText; anchors.centerIn: parent; text: lc.view.user.charAt(0).toUpperCase(); color: Theme.c("#FFFFFF"); font.pixelSize: 56; font.weight: Font.Bold }
        Image {
            anchors.fill: parent
            source: avatar.idx < avatar.candidates.length ? avatar.candidates[avatar.idx] : ""
            sourceSize: Qt.size(272, 272)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            onStatusChanged: if (status === Image.Error) avatar.idx++
        }
    }
    Item { width: 1; height: 12 }
    Text {
        font.family: Theme.fontText
        anchors.horizontalCenter: parent.horizontalCenter
        text: lc.view.user
        color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsDisplay; font.weight: Font.DemiBold
        style: Text.Raised; styleColor: Theme.c("#66000000")
    }
    Item { width: 1; height: 18 }

    LockPassword { id: password; view: lc.view; anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: shake }
    Text {
        font.family: Theme.fontText
        anchors.horizontalCenter: parent.horizontalCenter
        topPadding: 10
        height: 32
        text: lc.view.auth.message
        color: Theme.c("#FF8C98"); font.pixelSize: Theme.fsText; font.weight: Font.Medium
    }
}
