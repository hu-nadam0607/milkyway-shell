import QtQuick
import qs.core

// Leads to the notifications; lights up while there is something unread
EdgeTab {
    id: nt
    shaped: Prefs.o.notifTab
    on: bar.notifCount > 0
    taken: bar.notifPanelShown
    clickable: !Prefs.o.edgeNotifs
    onClicked: bar.toggleNotifsRequested()
    TabIcon { anchors.centerIn: parent; bar: nt.bar; lit: nt.lit; small: !nt.shaped }
}
