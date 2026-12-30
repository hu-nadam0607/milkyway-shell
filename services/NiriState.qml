import QtQuick
import Quickshell
import Quickshell.Io

// Workspaces and the focused window, straight from Niri's event stream
Scope {
    id: ns
    property var workspaces: []
    property string title: ""
    signal switched()

    property var _windows: ({})
    property int _focused: -1
    function _refreshTitle() {
        const w = ns._windows[ns._focused];
        ns.title = w ? (w.title || w.app_id || "") : "";
    }
    function focusWorkspace(idx) { Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(idx)]); }

    readonly property var handlers: ({
        WorkspacesChanged: e => { ns.workspaces = e.workspaces.sort((a, b) => a.idx - b.idx); },
        WorkspaceActivated: e => {
            ns.switched();
            ns.workspaces = ns.workspaces.map(w => ({ id: w.id, idx: w.idx, name: w.name, output: w.output, is_focused: w.id === e.id, is_active: w.id === e.id }));
        },
        WindowsChanged: e => {
            const map = {};
            ns._focused = -1;
            for (const w of e.windows) {
                map[w.id] = { title: w.title, app_id: w.app_id };
                if (w.is_focused) ns._focused = w.id;
            }
            ns._windows = map;
            ns._refreshTitle();
        },
        WindowOpenedOrChanged: e => {
            const w = e.window;
            ns._windows[w.id] = { title: w.title, app_id: w.app_id };
            if (w.is_focused) ns._focused = w.id;
            if (w.id === ns._focused) ns._refreshTitle();
        },
        WindowClosed: e => {
            delete ns._windows[e.id];
            if (e.id === ns._focused) { ns._focused = -1; ns.title = ""; }
        },
        WindowFocusChanged: e => { ns._focused = e.id !== null ? e.id : -1; ns._refreshTitle(); }
    })

    Process {
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    const event = JSON.parse(line), name = Object.keys(event)[0];
                    if (ns.handlers[name]) ns.handlers[name](event[name]);
                } catch (e) {}
            }
        }
    }
}
