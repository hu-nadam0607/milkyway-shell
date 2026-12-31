import QtQuick
import qs.components
import qs.core

// Heading, buttons, the pages of the section, and the current one of them
Item {
    id: body
    property var win
    readonly property var sys: win.sys
    readonly property string tab: win.tab

    Column {
        width: parent.width - buttons.width - 12
        Text { font.family: Theme.fontText; text: body.win.sections[body.win.section].title; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.Bold }
        Text {
            font.family: Theme.fontText
            readonly property bool news: body.sys.message !== ""
            width: parent.width; elide: Text.ElideRight
            text: news ? body.sys.message : body.win.pages[body.tab].desc
            color: news ? Theme.c("#FFD166") : Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText
        }
    }
    Row {
        id: buttons
        readonly property bool radio: body.tab === "wifi" || body.tab === "bt"
        anchors.right: parent.right
        height: 38; spacing: 10
        PillButton { visible: Prefs.changed(body.tab); anchors.verticalCenter: parent.verticalCenter; bar: body.win.bar; text: Tr.t("Reset"); onClicked: Prefs.reset(body.tab) }
        PillButton {
            visible: buttons.radio; anchors.verticalCenter: parent.verticalCenter; bar: body.win.bar; lit: body.sys.scanning
            text: body.sys.scanning ? Tr.t("Searching…") : Tr.t("Search")
            onClicked: body.sys.scan()
        }
        Toggle {
            visible: buttons.radio; anchors.verticalCenter: parent.verticalCenter; bar: body.win.bar
            on: Boolean(body.tab === "wifi" ? body.sys.wifi.enabled : body.sys.bt.powered)
            onToggled: body.sys.run([body.tab + "-toggle"])
        }
        PillButton { anchors.verticalCenter: parent.verticalCenter; bar: body.win.bar; text: "✕"; onClicked: body.win.bar.closeSettingsRequested() }
    }

    SetTabs { y: 48; width: parent.width; win: body.win }

    Flickable {
        id: flick
        y: 94; width: parent.width; height: parent.height - 94
        contentHeight: page.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Loader {
            id: page
            width: parent.width
            function load() { setSource(Qt.resolvedUrl(body.win.pages[body.tab].file), { win: body.win }); }
            Component.onCompleted: load()
            Connections { target: body; function onTabChanged() { page.load(); } }
            onLoaded: { flick.contentY = 0; enter.restart(); }
            onHeightChanged: if (height > 0) body.win.contentH = height
            transform: Translate { id: slide }
            ParallelAnimation {
                id: enter
                NumberAnimation { target: page; property: "opacity"; from: 0; to: 1; duration: Theme.ms(260); easing.type: Easing.OutCubic }
                NumberAnimation { target: slide; property: "y"; from: 18; to: 0; duration: Theme.ms(380); easing.type: Easing.OutCubic }
            }
        }
    }
}
