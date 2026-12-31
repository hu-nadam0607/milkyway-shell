import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.core

// Clock, date, portrait, password and the lock lights
Column {
    id: lc
    property var view
    function focusInput() { password.focusInput(); }

    Text {
        font.family: Theme.fontText
        anchors.horizontalCenter: parent.horizontalCenter
        id: clock
        text: When.digits(lc.view.now.getHours(), lc.view.now.getMinutes())
        color: Theme.c("#FFFFFF")
        font.pixelSize: Math.min(128, lc.view.midW * (When.half ? 0.29 : 0.32))
        font.weight: Font.Bold
        style: Text.Raised; styleColor: Theme.c("#55000000")
        // Morning or afternoon: before the figures in Hungarian, after them in English
        Text {
            font.family: Theme.fontText
            visible: When.half
            anchors.baseline: parent.baseline
            x: Tr.en ? parent.width + 4 : -width - 4
            text: When.sign(lc.view.now.getHours())
            color: lc.view.accent; font.pixelSize: Theme.fsDisplay; font.weight: Font.DemiBold
        }
    }
    Text {
        font.family: Theme.fontText
        anchors.horizontalCenter: parent.horizontalCenter
        text: When.date(lc.view.now)
        color: Theme.c("#E2ECF7")
        font.pixelSize: Theme.fsDisplay
        font.weight: Font.Medium
        style: Text.Raised; styleColor: Theme.c("#66000000")
    }

    Item { width: 1; height: 12 }

    // The portrait as the sun of the dashboard's clock: seconds, minutes and hours go around it
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 232; height: 232
        OrbitGauge {
            width: parent.width
            tail: 0.8
            p1: lc.view.hands[0]
            p2: lc.view.hands[1]
            p3: lc.view.hands[2]
            spin: lc.view.t * 0.12
            c1: lc.view.accent
            c2: lc.view.accent2
        }
        ClippingRectangle {
            id: avatar
            property var candidates: lc.view.faces ?? ["file://" + Quickshell.env("HOME") + "/.face", "file:///var/lib/AccountsService/icons/" + lc.view.user]
            property int idx: 0
            anchors.centerIn: parent
            width: 120; height: 120; radius: 60
            color: lc.view.tint(lc.view.accent, 0.35)
            border.width: 1
            border.color: lc.view.tint(lc.view.accent, 0.75)
            Text { font.family: Theme.fontText; anchors.centerIn: parent; text: lc.view.user.charAt(0).toUpperCase(); color: Theme.c("#FFFFFF"); font.pixelSize: 50; font.weight: Font.Bold }
            Image {
                anchors.fill: parent
                source: avatar.idx < avatar.candidates.length ? avatar.candidates[avatar.idx] : ""
                sourceSize: Qt.size(240, 240)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                onStatusChanged: if (status === Image.Error) avatar.idx++
            }
        }
    }
    Item { width: 1; height: 2 }
    Text {
        font.family: Theme.fontText
        anchors.horizontalCenter: parent.horizontalCenter
        text: lc.view.user
        color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsDisplay; font.weight: Font.DemiBold
        style: Text.Raised; styleColor: Theme.c("#66000000")
    }
    Item { width: 1; height: 12 }

    LockPassword { id: password; view: lc.view; anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: shake }
    Item { width: 1; height: 10 }
    LockLights { view: lc.view; anchors.horizontalCenter: parent.horizontalCenter }
}
