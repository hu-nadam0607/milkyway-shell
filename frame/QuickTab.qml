import QtQuick
import qs.core

// Leads to the quick switches; stays lit while game mode is on
EdgeTab {
    id: qt
    shaped: Prefs.o.quickTab
    on: bar.gameMode
    taken: bar.quickPanelShown
    clickable: !Prefs.o.edgeQuick
    onClicked: bar.toggleQuickRequested()
    QuickIcon { anchors.centerIn: parent; bar: qt.bar; lit: qt.lit; small: !qt.shaped }
}
