import QtQuick
import qs.core

// The pages of a section side by side, with a light that glides to the current one
Rectangle {
    id: st
    property var win
    readonly property var bar: win.bar
    property real atX: 3
    property real atW: 60
    height: 34; radius: 12
    color: Theme.c("#0CFFFFFF"); border.width: 1; border.color: Theme.c("#14FFFFFF")

    Morph { id: mx; to: st.atX; epsilon: 0.1; response: 0.38; damping: 0.86 }
    Morph { id: mw; to: st.atW; epsilon: 0.1; response: 0.38; damping: 1.0 }
    Rectangle {
        x: mx.value; y: 3; width: mw.value; height: parent.height - 6; radius: 9
        color: st.bar.alphaColor(st.bar.accentColor, 0.28)
        border.width: 1; border.color: st.bar.alphaColor(st.bar.accentColor, 0.6)
    }
    Row {
        x: 3; y: 3; height: parent.height - 6
        Repeater {
            model: st.win.sections[st.win.section].pages
            Item {
                id: tab
                required property string modelData
                readonly property bool sel: st.win.tab === modelData
                function mark() { if (sel) { st.atX = 3 + x; st.atW = width; } }
                onSelChanged: mark()
                onXChanged: mark()
                onWidthChanged: mark()
                Component.onCompleted: mark()
                width: lbl.implicitWidth + 30; height: parent.height
                Text {
                    id: lbl
                    anchors.centerIn: parent
                    font.family: Theme.fontText; font.pixelSize: Theme.fsText; font.weight: Font.Medium
                    text: st.win.pages[tab.modelData].title
                    color: tab.sel ? Theme.c("#FFFFFF") : (ma.containsMouse ? Theme.c("#DCE7F4") : Theme.c("#9FB2C6"))
                    Behavior on color { ColorAnimation { duration: Theme.ms(150) } }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: st.win.setTab(tab.modelData) }
            }
        }
    }
}
