import QtQuick
import Quickshell
import qs.components
import qs.core

Column {
    id: root

    property bool open: false
    property string searchQuery: ""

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
    function refresh() { root.filteredApps = root.search(); rows.toStart(); }
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { if (root.open) settle.restart(); }
    }
    // Something got installed while the list is open: take it in, but stay where we are
    Timer {
        id: settle
        interval: 200
        onTriggered: {
            root.filteredApps = root.search();
            rows.stay();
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
        // What starts with the text comes first, then what has a word starting with it
        const rank = app => {
            const name = (app.name || "").toLowerCase();
            return q === "" || name.startsWith(q) ? 0 : name.includes(" " + q) ? 1 : 2;
        };
        result.sort((a, b) => rank(a) - rank(b) || (a.name || "").localeCompare(b.name || ""));
        return result;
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
        color: Prefs.o.capSunk ? "transparent" : Theme.bgInput
        border.color: root.tint(searchInput.activeFocus ? 0.95 : 0.55)
        border.width: Prefs.o.capSunk ? 0 : 1.5

        CapsuleGlass {
            visible: Prefs.o.capSunk
            anchors.fill: parent
            radius: 12
            tint: root.accent
            hot: searchInput.activeFocus
        }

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
                Keys.onDownPressed: rows.move(1)
                Keys.onUpPressed: rows.move(-1)
                Keys.onReturnPressed: root.launchItem(root.filteredApps[rows.selected])
                Keys.onEnterPressed: root.launchItem(root.filteredApps[rows.selected])

                Text {
                    font.family: Theme.fontText
                    anchors.fill: parent
                    text: Tr.t("Search apps… (> commands)")
                    color: Theme.textMuted
                    font.pixelSize: Theme.fsText
                    visible: searchInput.text === ""
                }
            }
        }
    }

    RowList {
        id: rows
        width: parent.width
        count: root.filteredApps.length
        rowH: root.isCommandMode ? 44 : 36
        live: root.open
        accent: root.accent
        delegate: LauncherRow {
            required property int modelData
            launcher: root
            list: rows
            index: rows.rowOf(modelData)
            width: rows.width
            y: rows.yOf(index)
        }
    }
}
