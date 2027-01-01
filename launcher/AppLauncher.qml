import QtQuick
import Quickshell
import qs.components
import qs.core
import "calc.js" as Calc

Column {
    id: root

    property bool open: false
    property var niri: null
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
            const t = needle.match(/^(?:timer|countdown|idozito|időzítő)(?:\s+(.*))?$/);
            if (t) return Commands.timers((t[1] || "").trim()).map(c => Object.assign({ isCommand: true }, c));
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
        // Pinned ones lead, in the order they were given; among equals the one used more often
        const keyed = result.map(app => ({ app: app, pin: Launches.pins.indexOf(app.id), rank: rank(app), points: Launches.points(app.id) }));
        keyed.sort((a, b) => (b.pin >= 0) - (a.pin >= 0) || a.pin - b.pin || a.rank - b.rank || b.points - a.points || (a.app.name || "").localeCompare(b.app.name || ""));
        return root.sums(raw).concat(root.windows(q), keyed.map(k => k.app));
    }
    function sums(raw) {
        const v = Calc.sum(raw);
        return v === null ? [] : [{ isSum: true, name: "= " + Calc.show(v, Tr.comma, true), copy: Calc.show(v, Tr.comma, false), glyph: "󰃬", tag: Tr.t("Enter: copy") }];
    }
    // Open windows with a word that starts with the text, in their title or in the name of the program. From the second letter on,
    // because a single one fits nearly every title.
    function windows(q) {
        if (q.length < 2 || !root.niri) return [];
        const inWord = c => /\d/.test(c) || c.toUpperCase() !== c;
        const hit = s => { const t = s.toLowerCase(); let i = t.indexOf(q); while (i > 0 && inWord(t[i - 1])) i = t.indexOf(q, i + 1); return i !== -1; };
        return root.niri.openWindows().map(w => {
            const app = DesktopEntries.heuristicLookup(w.app), name = app ? app.name : w.app;
            return { isWindow: true, id: w.id, name: w.title || name, app: name, icon: app ? app.icon : w.app, focused: w.focused,
                     tag: Tr.f("workspace %1", w.workspace), hit: hit(name) || hit(w.app) ? 2 : hit(w.title) ? 1 : 0 };
        }).filter(w => w.hit > 0).sort((a, b) => a.focused - b.focused || b.hit - a.hit || a.name.localeCompare(b.name)).slice(0, 5);
    }

    function isApp(item) { return Boolean(item && item.id && !item.isWindow && !item.isCommand && !item.isSum); }
    function pin(item, follow) {
        if (!root.isApp(item)) return;
        Launches.pin(item.id);
        root.filteredApps = root.search();
        rows.stay();
        if (follow) rows.move(root.filteredApps.indexOf(item) - rows.selected);       // pressed again, it is the same one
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
        if (item.timer) { Countdown.start(item.timer); root.requestClose(); return; }
        if (item.timerDo) { Countdown[item.timerDo](); root.requestClose(); return; }
        if (item.isWindow) { root.requestClose(); root.niri.focusWindow(item.id); return; }
        if (item.isSum) { Quickshell.execDetached(["wl-copy", "--", item.copy]); root.requestClose(); return; }
        if (item.isCommand) {
            root.requestClose();
            Apps.run(["sh", "-c", item.cmd]);
            return;
        }
        Launches.started(item.id);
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
                Keys.onPressed: e => { if (e.key === Qt.Key_P && (e.modifiers & Qt.ControlModifier)) { e.accepted = true; root.pin(root.filteredApps[rows.selected], true); } }
                Keys.onDownPressed: rows.move(1)
                Keys.onUpPressed: rows.move(-1)
                Keys.onReturnPressed: root.launchItem(root.filteredApps[rows.selected])
                Keys.onEnterPressed: root.launchItem(root.filteredApps[rows.selected])

                Text {
                    font.family: Theme.fontText
                    anchors.fill: parent
                    text: Tr.t("Apps, windows, sums… (> commands)")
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
