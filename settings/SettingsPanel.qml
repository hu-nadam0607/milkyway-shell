import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core
import qs.services

// Settings (Mod+I), unfolding from the middle of the bar. Window and pages only exist while it is open.
PanelWindow {
    id: win
    required property var bar
    readonly property bool open: bar.settingsOpen
    readonly property string tab: pages[bar.settingsTab] !== undefined ? bar.settingsTab : "wifi"

    // What is in the list on the left, and the pages each of them holds
    readonly property var sections: [
        { icon: "󰖩", title: Tr.t("Kapcsolatok"), pages: ["wifi", "bt"] },
        { icon: "󰍹", title: Tr.t("Kijelző"), pages: ["screen", "night", "idle"] },
        { icon: "󰕾", title: Tr.t("Hang és bevitel"), pages: ["audio", "keys", "mouse"] },
        { icon: "󰏘", title: Tr.t("Megjelenés"), pages: ["style", "glass", "motion"] },
        { icon: "󱂩", title: Tr.t("Sáv és Island"), pages: ["bar", "island", "notif", "edges"] },
        { icon: "󰀻", title: Tr.t("Programok"), pages: ["apps", "auto", "clip", "updates"] },
        { icon: "󰒓", title: Tr.t("Rendszer"), pages: ["general", "date", "about"] }
    ]
    // To add a page: a line here, its name in a section above, its file next to this one, and its defaults in core/Prefs.qml
    readonly property var pages: ({
        wifi: { file: "SettingsWifi.qml", title: "Wi-Fi", desc: Tr.t("Hálózatok, rejtett és céges csatlakozás, VPN") },
        bt: { file: "SettingsBt.qml", title: "Bluetooth", desc: Tr.t("Párosítás, csatlakozás, fájlküldés és -fogadás") },
        screen: { file: "SettingsScreen.qml", title: "Monitor", desc: Tr.t("Felbontás, frissítés, elrendezés") },
        night: { file: "SettingsNight.qml", title: "Night Shift", desc: Tr.t("Melegebb képernyőszínek éjszakára") },
        idle: { file: "SettingsIdle.qml", title: Tr.t("Tétlenség"), desc: Tr.t("Elsötétítés, zárolás, kijelző kikapcsolása") },
        audio: { file: "SettingsAudio.qml", title: Tr.t("Hang"), desc: Tr.t("Kimenetek, bemenetek, alkalmazások hangereje") },
        keys: { file: "SettingsKeys.qml", title: Tr.t("Billentyűzet"), desc: Tr.t("Kiosztás, Num Lock, ismétlés") },
        mouse: { file: "SettingsMouse.qml", title: Tr.t("Egér"), desc: Tr.t("Mutató, görgetés, ablakváltás") },
        style: { file: "SettingsStyle.qml", title: Tr.t("Téma és színek"), desc: Tr.t("Világos vagy sötét, kiemelőszín, betűméret") },
        glass: { file: "SettingsGlass.qml", title: Tr.t("Üveghatás"), desc: Tr.t("Átlátszóság, blur, árnyék") },
        motion: { file: "SettingsMotion.qml", title: Tr.t("Animációk"), desc: Tr.t("Tempó, rugalmasság, háttérkép") },
        bar: { file: "SettingsBar.qml", title: Tr.t("Sáv"), desc: Tr.t("Mi látszik, és mi van kapszulában") },
        island: { file: "SettingsIsland.qml", title: "Island", desc: Tr.t("Mit mutat csukva és kinyitva, rövid jelzések") },
        notif: { file: "SettingsNotif.qml", title: Tr.t("Értesítések"), desc: Tr.t("Ne zavarjanak, időzítés, képernyőzár") },
        edges: { file: "SettingsEdges.qml", title: Tr.t("Nyitás egérre"), desc: Tr.t("Mi nyíljon a képernyő széléről, és milyen gyorsan") },
        apps: { file: "SettingsApps.qml", title: Tr.t("Megnyitás"), desc: Tr.t("Melyik program nyissa meg a fájlokat és a linkeket") },
        auto: { file: "SettingsAuto.qml", title: Tr.t("Automatikus indítás"), desc: Tr.t("Mi induljon el bejelentkezéskor") },
        clip: { file: "SettingsClip.qml", title: Tr.t("Vágólap"), desc: Tr.t("Előzmények, megnyitás: Mod+C") },
        updates: { file: "SettingsUpdates.qml", title: Tr.t("Frissítések"), desc: Tr.t("Szól, ha van új verzió a telepített programokból") },
        general: { file: "SettingsGeneral.qml", title: Tr.t("Általános"), desc: Tr.t("Nyelv, üdvözlőképernyő, időjárás helye") },
        date: { file: "SettingsDate.qml", title: Tr.t("Dátum és idő"), desc: Tr.t("12 vagy 24 órás kijelzés, a dátum sorrendje") },
        about: { file: "SettingsAbout.qml", title: "About", desc: Tr.t("Rendszer, verziók, frissítés") }
    })
    readonly property int section: sections.findIndex(s => s.pages.includes(tab))

    // --- What the pages work with ---
    readonly property alias sys: sys
    readonly property alias style: style
    SysBackend { id: sys; kind: win.tab; onJoined: win.refocus() }
    StyleWriter { id: style; onFailed: text => sys.say(text) }
    Timer { interval: 3000; repeat: true; running: win.open; onTriggered: sys.refresh(win.tab) }
    Connections {
        target: win.bar.bt
        function onResult(ok, text) { if (win.open && win.tab === "bt") { sys.say(text); sys.refresh("bt"); } }
    }

    function refocus() { focusItem.forceActiveFocus(); }
    function setTab(t) { sys.form = null; bar.settingsTabSelected(t); sys.refresh(t); refocus(); }
    function setSection(i) { if (i !== section) setTab(sections[i].pages[0]); }
    function stepSection(d) { setSection((section + d + sections.length) % sections.length); }
    function stepTab(d) { const p = sections[section].pages; setTab(p[(p.indexOf(tab) + d + p.length) % p.length]); }
    onOpenChanged: {
        sys.form = null;
        sys.message = "";
        focusItem.hadFocus = false;
        if (open) { ["wifi", "bt", "audio"].forEach(sys.refresh); refocus(); }
    }

    // --- Shape: widens first while it comes down, then flows back into the bar ---
    readonly property real targetW: 920
    readonly property real navRow: Math.min(52, (maxH - 120) / sections.length)
    property real contentH: 340               // height of the current page
    readonly property real maxH: Math.min(700, bar.scrH - 130)
    readonly property real targetH: Math.min(maxH, Math.max(120 + navRow * sections.length, 140 + contentH))
    Morph { id: openM; to: win.open ? 1 : 0; response: to > 0 ? 0.52 : 0.38; damping: to > 0 ? 0.82 : 1.0 }
    Morph { id: wideM; to: win.open ? 1 : 0; response: to > 0 ? 0.40 : 0.44; damping: to > 0 ? 0.88 : 1.0 }
    Morph { id: heightM; to: win.targetH; epsilon: 0.05; response: 0.44; damping: 0.90; instant: openM.value < 0.02 }
    readonly property real p: Math.max(0, openM.value)
    readonly property bool moving: openM.clock.running
    readonly property real viewH: Math.min(maxH, heightM.value)
    readonly property real dw: 150 + (targetW - 150) * Math.max(0, wideM.value)
    readonly property real dh: Math.min(maxH + 24, heightM.value * p)
    readonly property real topY: bar.dropTopOffset

    screen: bar.screen
    anchors { top: true }
    margins { top: bar.barH - bar.dropTopOffset }
    implicitWidth: targetW + 100
    implicitHeight: maxH + 50
    exclusiveZone: 0
    color: "transparent"
    visible: open || p > 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "milkyway-settings"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region { x: (win.width - win.targetW) / 2; y: win.topY; width: win.open ? win.targetW : 0; height: win.open ? win.targetH : 0 }

    MorphSurface {
        anchors.fill: parent
        bar: win.bar
        sx: (win.bar.scrW - win.width) / 2
        sy: win.bar.barH - win.bar.dropTopOffset
        edgeTop: win.topY
        box: Qt.rect((win.width - win.dw) / 2, -300, win.dw, 300 + win.topY + win.dh)
        fillet: Math.min(22, win.dh * 0.5)
        corner: Math.min(24, win.dh * 0.45)
        amount: Math.min(1, Math.max(0, (win.dh - 0.5) / 20))
    }

    FocusScope {
        id: focusItem
        x: (win.width - win.dw) / 2
        y: win.topY
        width: win.dw; height: win.dh
        clip: true
        focus: true
        // Clicking anywhere else takes the focus away and closes the panel
        property bool hadFocus: false
        readonly property bool winActive: Window.active
        onWinActiveChanged: { if (winActive) hadFocus = true; else if (hadFocus && win.open) win.bar.closeSettingsRequested(); }
        Keys.onEscapePressed: if (sys.form !== null) { sys.form = null; win.refocus(); } else win.bar.closeSettingsRequested()
        Keys.onUpPressed: win.stepSection(-1)
        Keys.onDownPressed: win.stepSection(1)
        Keys.onLeftPressed: win.stepTab(-1)
        Keys.onRightPressed: win.stepTab(1)

        Loader {
            // Fixed size, so nothing reflows while the panel opens
            width: win.targetW; height: win.maxH
            x: (win.dw - win.targetW) / 2
            active: win.visible
            opacity: Math.max(0, Math.min(1, (win.p - 0.3) / 0.6))
            sourceComponent: Item {
                id: inner
                readonly property var host: win      // the children have a "win" of their own
                SettingsNav { x: 18; y: 16; width: 208; height: win.viewH - 32; win: inner.host }
                Rectangle { x: 238; y: 18; width: 1; height: win.viewH - 36; color: Theme.c("#1AFFFFFF") }
                SettingsBody { x: 256; y: 16; width: win.targetW - 276; height: win.viewH - 32; win: inner.host }
            }
        }
    }
}
