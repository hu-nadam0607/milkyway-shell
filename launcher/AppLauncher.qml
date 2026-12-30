import QtQuick
import Quickshell
import qs.components
import qs.core

Column {
    id: root

    property bool open: false
    property string searchQuery: ""
    property int selectedIndex: 0

    signal requestClose()

    spacing: 8

    readonly property bool isCommandMode: root.searchQuery.trim().startsWith(">")

    property color accent: Theme.accent
    property color accent2: accent
    function tint(a) { return Qt.rgba(root.accent.r, root.accent.g, root.accent.b, a); }

    readonly property var commands: Commands.list

    // Worked out when the launcher opens and as you type; nothing is kept up to date while it is closed
    property var filteredApps: []
    onSearchQueryChanged: if (root.open) root.refresh()
    function refresh() { root.filteredApps = root.search(); root.toStart(); }
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { if (root.open) settle.restart(); }
    }
    // Something got installed while the list is open: take it in, but stay where we are
    Timer {
        id: settle
        interval: 200
        onTriggered: {
            const sel = root.selectedIndex, first = root.firstRow;
            root.filteredApps = root.search();
            root.selectedIndex = Math.max(0, Math.min(sel, root.filteredApps.length - 1));
            root.firstRow = Math.max(0, Math.min(first, root.filteredApps.length - root.shown));
            root.pos = root.firstRow * root.step;
        }
    }
    function search() {
        const raw = root.searchQuery.trim();
        if (raw.startsWith(">")) {
            const needle = raw.substring(1).trim().toLowerCase();
            const find = (list, w) => list.filter(c => w === "" || c.keys.split(" ").some(k => k.startsWith(w))).map(c => Object.assign({ isCommand: true }, c));
            const m = needle.match(/^(?:scheme|theme|tema|téma)(?:\s+(.*))?$/);
            return m ? find(Commands.schemes, m[1] || "") : find(root.commands, needle);
        }

        const all = DesktopEntries.applications.values;
        if (!all) return [];
        const q = raw.toLowerCase();
        const result = [];
        for (let i = 0; i < all.length; i++) {
            const app = all[i];
            if (!app || app.noDisplay) continue;
            const name = (app.name || "").toLowerCase();
            const generic = (app.genericName || "").toLowerCase();
            if (q === "" || name.indexOf(q) !== -1 || generic.indexOf(q) !== -1) {
                result.push(app);
            }
        }
        result.sort((a, b) => (a.name || "").localeCompare(b.name || ""));
        return result;
    }

    // --- Scrolling, always by whole rows: firstRow is the topmost one showing ---
    readonly property real rowH: root.isCommandMode ? 44 : 36
    readonly property real step: rowH + 2
    readonly property int shown: Math.min(8, root.filteredApps.length)
    property int firstRow: 0
    property real pos: 0                 // how far the list is scrolled, in pixels
    function toStart() { glide.stop(); root.selectedIndex = 0; root.firstRow = 0; root.pos = 0; }
    function scrollTo(row) {
        const t = Math.max(0, Math.min(root.filteredApps.length - root.shown, row));
        if (t === root.firstRow) return;
        root.firstRow = t;
        glide.restart();
    }
    function move(by) {
        const n = root.filteredApps.length;
        if (n === 0) return;
        const i = (root.selectedIndex + by + n) % n;
        root.selectedIndex = i;
        if (i < root.firstRow) root.scrollTo(i); else if (i >= root.firstRow + root.shown) root.scrollTo(i - root.shown + 1);
    }
    NumberAnimation { id: glide; target: root; property: "pos"; to: root.firstRow * root.step; duration: 230; easing.type: Easing.OutQuint }

    // One notch is two rows; touchpads send smaller bits that add up
    WheelHandler {
        property real rest: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => {
            rest += e.angleDelta.y / 60;
            const rows = Math.trunc(rest), was = root.firstRow;
            if (rows === 0) return;
            rest -= rows;
            root.scrollTo(root.firstRow - rows);
            // The selection stays under the pointer
            const row = Math.floor((point.position.y - area.y) / root.step);
            root.selectedIndex = row >= 0 && row < root.shown ? root.firstRow + row : root.selectedIndex + root.firstRow - was;
        }
    }

    // Rows slide under a resting pointer while scrolling; only a pointer that really moved may select
    property point lastPointer
    function pointAt(index, x, y) {
        if (x === root.lastPointer.x && y === root.lastPointer.y) return;
        root.lastPointer = Qt.point(x, y);
        root.selectedIndex = index;
    }

    function resetAndFocus() {
        root.searchQuery = "";
        root.refresh();
        searchInput.forceActiveFocus();
    }

    function launchItem(item) {
        if (!item) return;
        if (item.fill) { searchInput.text = item.fill; return; }      // goes on with a second step
        if (item.scheme) { Prefs.o.scheme = item.scheme; root.requestClose(); return; }
        if (item.isCommand) {
            root.requestClose();
            Apps.run(["sh", "-c", item.cmd]);
            return;
        }
        Apps.run(item.command, item.workingDirectory);
        root.requestClose();
    }

    Rectangle {
        width: parent.width
        height: 36
        radius: 12
        color: Theme.bgInput
        border.color: root.tint(searchInput.activeFocus ? 0.95 : 0.55)
        border.width: 1.5

        Row {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10

            GalaxyIcon {
                width: 22; height: 22
                c1: root.accent
                c2: root.accent2
                // Turns while you type
                lively: searchInput.text !== ""
                anchors.verticalCenter: parent.verticalCenter
            }

            TextInput {
                font.family: Theme.fontText
                id: searchInput
                width: parent.width - 36
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.textPrimary
                font.pixelSize: Theme.fsText
                clip: true
                selectByMouse: true
                text: root.searchQuery

                onTextChanged: root.searchQuery = text

                Keys.onEscapePressed: root.requestClose()
                Keys.onDownPressed: root.move(1)
                Keys.onUpPressed: root.move(-1)
                Keys.onReturnPressed: {
                    if (root.filteredApps.length > 0 && root.selectedIndex < root.filteredApps.length)
                        root.launchItem(root.filteredApps[root.selectedIndex]);
                }
                Keys.onEnterPressed: {
                    if (root.filteredApps.length > 0 && root.selectedIndex < root.filteredApps.length)
                        root.launchItem(root.filteredApps[root.selectedIndex]);
                }

                Text {
                    font.family: Theme.fontText
                    anchors.fill: parent
                    text: Tr.t("Alkalmazás keresése… (> parancsok)")
                    color: Theme.textMuted
                    font.pixelSize: Theme.fsText
                    visible: searchInput.text === ""
                }
            }
        }
    }

    Item {
        id: area
        width: parent.width
        height: Math.max(0, root.shown * root.step - 2)

        Item {
            anchors.fill: parent
            clip: true

            // A single marker that glides to the next row
            Rectangle {
                property real at: root.selectedIndex * root.step
                Behavior on at { enabled: root.open; NumberAnimation { duration: 210; easing.type: Easing.OutQuint } }
                width: parent.width
                height: root.rowH
                y: at - root.pos
                radius: 10
                color: root.tint(0.22)
                visible: root.filteredApps.length > 0
                Behavior on height { enabled: root.open; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                Rectangle {
                    width: 3; height: parent.height - 18; radius: 1.5
                    x: 3; anchors.verticalCenter: parent.verticalCenter
                    color: root.accent
                }
            }

            // Ten rows are enough for any number of apps: one that leaves at the top comes back at the bottom.
            // Nothing is created while scrolling. (A ListView did this too, but now and then it took Qt down with it.)
            Repeater {
                id: rows
                model: 10
                LauncherRow {
                    required property int modelData
                    readonly property int base: Math.floor(root.pos / root.step)
                    launcher: root
                    index: base + (((modelData - base) % rows.count) + rows.count) % rows.count
                    width: area.width
                    y: index * root.step - root.pos
                }
            }
        }

        // Where we are in the list
        Rectangle {
            readonly property real part: root.shown / Math.max(1, root.filteredApps.length)
            visible: part < 1
            x: parent.width + 3
            width: 3; radius: 1.5
            height: Math.max(24, parent.height * part)
            y: (parent.height - height) * root.pos / Math.max(1, (root.filteredApps.length - root.shown) * root.step)
            color: root.tint(0.55)
        }
    }
}
