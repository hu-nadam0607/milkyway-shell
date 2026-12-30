import QtQuick
import qs.components
import qs.core

// The list of pages: planets on one orbit, with the selection gliding between them
Item {
    id: nav
    property var win
    readonly property var bar: win.bar
    readonly property real rowH: win.navRow

    function status(page) {
        const w = win.sys.wifi, b = win.sys.bt;
        switch (page) {
        case "wifi": return w.activeSsid || (w.ethernet ? Tr.t("Vezetékes") : (w.enabled ? Tr.t("Nincs kapcsolat") : (w.ok ? Tr.t("Kikapcsolva") : "…")));
        case "bt": return !b.powered ? (b.ok ? Tr.t("Kikapcsolva") : "…") : (b.connected.length > 0 ? b.connected.length + Tr.t(" csatlakozva") : Tr.t("Bekapcsolva"));
        case "audio": return (win.sys.audio.sinks || []).length + Tr.t(" kimenet");
        case "screen": return bar.screen ? (bar.others.length > 0 ? Tr.f("%1 monitor", bar.others.length + 1) : bar.screen.width + " × " + bar.screen.height) : "";
        case "input": return Tr.t("Kiosztás, sebesség");
        case "style": return bar.accentFixed ? Tr.t("Saját szín") : Tr.t("Szín a háttérképből");
        case "bar": return Tr.t("Elemek és egérnyitás");
        case "motion": return Tr.t("Tempó ") + Prefs.o.tempo + "%";
        case "notif": return Prefs.o.dnd ? Tr.t("Némítva") : Tr.t("Bekapcsolva");
        case "night": return Night.on ? Tr.t("Bekapcsolva") : (Prefs.o.nightAuto ? Tr.t("Időzítve") : Tr.t("Kikapcsolva"));
        case "idle": return Prefs.o.idleOn ? Tr.t("Bekapcsolva") : Tr.t("Kikapcsolva");
        case "apps": return Tr.t("Megnyitás, indulás");
        case "clock": return Prefs.o.city;
        }
        return Tr.t("Rendszer és verziók");
    }

    Row {
        spacing: 12; height: 40
        GalaxyIcon { width: 38; height: 38; anchors.verticalCenter: parent.verticalCenter; c1: nav.bar.accentColor; c2: nav.bar.accent2Color; lively: headHover.hovered || nav.win.moving }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Text { font.family: Theme.fontText; text: Tr.t("Beállítások"); color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.Bold }
            Text { font.family: Theme.fontText; text: "milkyway-shell"; color: nav.bar.accentColor; font.pixelSize: Theme.fsText }
        }
        HoverHandler { id: headHover }
    }

    Item {
        y: 56; width: parent.width; height: nav.rowH * nav.win.order.length
        Rectangle { x: 26; y: nav.rowH / 2; width: 2; height: parent.height - nav.rowH; color: Theme.c("#1CFFFFFF") }

        Morph { id: at; to: Math.max(0, nav.win.order.indexOf(nav.win.tab)); response: 0.42; damping: 0.80 }
        Rectangle {
            // Stretches like a drop while it moves
            readonly property real pull: Math.min(20, Math.abs(at.velocity) * 1.6)
            y: at.value * nav.rowH + 2 - pull / 2
            width: parent.width; height: nav.rowH - 4 + pull; radius: 16
            border.width: 1; border.color: nav.bar.alphaColor(nav.bar.accentColor, 0.55)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: nav.bar.alphaColor(nav.bar.accentColor, 0.34) }
                GradientStop { position: 1; color: nav.bar.alphaColor(nav.bar.accent2Color, 0.08) }
            }
        }

        Repeater {
            model: nav.win.order
            Item {
                id: it
                required property string modelData
                required property int index
                readonly property bool sel: nav.win.tab === modelData
                // The rows float in one after the other
                readonly property real come: Math.max(0, Math.min(1, (nav.win.p - 0.25 - index * 0.03) / 0.45))
                x: -26 * (1 - come); y: index * nav.rowH
                opacity: come
                width: parent.width; height: nav.rowH
                Rectangle {
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    width: 34; height: 34; radius: 17
                    scale: it.sel ? 1.06 : (ma.containsMouse ? 1.04 : 1)
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    border.width: 1; border.color: nav.bar.alphaColor(it.sel ? nav.bar.accent2Color : nav.bar.accentColor, it.sel ? 0.95 : 0.4)
                    gradient: Gradient {
                        GradientStop { position: 0; color: it.sel ? nav.bar.accentColor : Theme.c("#232B3A") }
                        GradientStop { position: 1; color: it.sel ? Qt.darker(nav.bar.accentColor, 2.2) : Theme.c("#141A26") }
                    }
                    Text { anchors.centerIn: parent; text: nav.win.pages[it.modelData].icon; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: it.sel ? "#FFFFFF" : nav.bar.accentColor }
                }
                Column {
                    x: 56; width: parent.width - 66; anchors.verticalCenter: parent.verticalCenter
                    Text { font.family: Theme.fontText; text: nav.win.pages[it.modelData].title; color: it.sel ? Theme.c("#FFFFFF") : Theme.c("#DCE7F4"); font.pixelSize: Theme.fsText; font.weight: it.sel ? Font.DemiBold : Font.Medium }
                    Text { font.family: Theme.fontText; width: parent.width; elide: Text.ElideRight; text: nav.status(it.modelData); color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText; textFormat: Text.PlainText }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nav.win.setTab(it.modelData) }
            }
        }
    }
    Text { font.family: Theme.fontText; x: 10; anchors.bottom: parent.bottom; text: Tr.t("Esc  •  Bezárás"); color: Theme.c("#7E91A8"); font.pixelSize: Theme.fsText }
}
