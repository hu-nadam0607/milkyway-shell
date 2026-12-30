import QtQuick
import Quickshell
import qs.core

// Menu entries; a submenu unfolds in place below its own entry
Column {
    id: ml
    property var bar
    property var menu: null
    signal done()
    spacing: 2

    QsMenuOpener { id: opener; menu: ml.menu }
    Repeater {
        model: opener.children
        Column {
            id: en
            required property var modelData
            property bool expanded: false
            width: ml.width
            Rectangle { visible: en.modelData.isSeparator; width: parent.width - 16; height: 1; x: 8; color: Theme.c("#1AFFFFFF") }
            Rectangle {
                visible: !en.modelData.isSeparator
                width: parent.width; height: 30; radius: 8
                opacity: en.modelData.enabled ? 1 : 0.45
                color: ma.containsMouse && en.modelData.enabled ? ml.bar.alphaColor(ml.bar.accentColor, 0.22) : "transparent"
                Text {
                    font.family: Theme.fontText
                    anchors.left: parent.left; anchors.leftMargin: 10
                    anchors.right: mark.left; anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: en.modelData.text
                    color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText; elide: Text.ElideRight; textFormat: Text.PlainText
                }
                Text {
                    id: mark
                    anchors.right: parent.right; anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: en.modelData.hasChildren ? (en.expanded ? "󰅀" : "󰅂") : (en.modelData.buttonType !== QsMenuButtonType.None && en.modelData.checkState === Qt.Checked ? "󰄬" : "")
                    font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: ml.bar.accentColor
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: en.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (!en.modelData.enabled) return;
                        if (en.modelData.hasChildren) { en.expanded = !en.expanded; return; }
                        en.modelData.triggered();
                        ml.done();
                    }
                }
            }
            Loader {
                id: sub
                x: 12
                width: parent.width - 12
                active: en.expanded
                source: active ? "TrayMenuList.qml" : ""
                onLoaded: { item.width = Qt.binding(() => sub.width); item.bar = ml.bar; item.menu = en.modelData; }
                Connections { target: sub.item; ignoreUnknownSignals: true; function onDone() { ml.done(); } }
            }
        }
    }
}
