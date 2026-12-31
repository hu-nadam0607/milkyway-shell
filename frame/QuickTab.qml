import QtQuick
import qs.core

// Leads to the quick switches, on the bottom edge beside the right corner; stays lit while game mode is on or the screen is being recorded
EdgeTab {
    id: qt
    onBottom: true
    shaped: Prefs.o.quickTab
    on: bar.gameMode || Boolean(bar.recorder?.active)
    taken: bar.quickPanelShown
    clickable: !Prefs.o.edgeQuick
    onClicked: bar.toggleQuickRequested()
    QuickIcon { anchors.centerIn: parent; bar: qt.bar; lit: qt.lit; small: !qt.shaped }
}
