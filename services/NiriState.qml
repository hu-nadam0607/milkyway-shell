import QtQuick
import Quickshell
import Quickshell.Io

// Workspaces, the focused window and the title belonging to each screen, straight from Niri's event stream
Scope {
    id: ns
    property var workspaces: []
    property string title: ""            // of the focused window
    property var titles: ({})            // screen name -> title of the window in use there
    signal switched(string output)
    property var layouts: []             // keyboard layouts
    signal layoutSwitched(string name)
    property bool overview: false
    property var casts: ({})             // who gets the picture of the screen: stream id -> cast
    signal configFailed()                // Niri could not read its configuration and keeps the old one

    property var _windows: ({})
    property int _focused: -1
    function _keep(w) { return { title: w.title, app_id: w.app_id, workspace_id: w.workspace_id }; }
    // For the launcher, asked while somebody types: [{ id, title, app, workspace, focused }]
    function openWindows() {
        return Object.keys(ns._windows).map(id => {
            const w = ns._windows[id], ws = ns.workspaces.find(s => s.id === w.workspace_id);
            return { id: Number(id), title: w.title || "", app: w.app_id || "", workspace: ws ? ws.name || String(ws.idx) : "", focused: Number(id) === ns._focused };
        });
    }
    function focusWindow(id) { Quickshell.execDetached(["niri", "msg", "action", "focus-window", "--id", String(id)]); }
    function _refreshTitle() {
        const name = w => w ? (w.title || w.app_id || "") : "";
        ns.title = name(ns._windows[ns._focused]);
        const t = {};
        for (const w of ns.workspaces) if (w.is_active) t[w.output] = name(ns._windows[w.active_window_id]);
        ns.titles = t;
    }
    // Niri switches on the screen in use, so with several of them it has to go to the right one first
    function focusWorkspace(idx, output) {
        if (Quickshell.screens.length > 1 && output) Quickshell.execDetached(["sh", "-c", "niri msg action focus-monitor \"$1\" && niri msg action focus-workspace \"$2\"", "_", output, String(idx)]);
        else Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(idx)]);
    }

    readonly property var handlers: ({
        ConfigLoaded: e => { if (e.failed) ns.configFailed(); },
        CastsChanged: e => { const m = {}; for (const c of e.casts) m[c.stream_id] = c; ns.casts = m; },
        CastStartedOrChanged: e => ns.casts = Object.assign({}, ns.casts, { [e.cast.stream_id]: e.cast }),
        CastStopped: e => { const m = Object.assign({}, ns.casts); delete m[e.stream_id]; ns.casts = m; },
        OverviewOpenedOrClosed: e => ns.overview = e.is_open,
        KeyboardLayoutsChanged: e => ns.layouts = e.keyboard_layouts.names,
        KeyboardLayoutSwitched: e => ns.layoutSwitched(ns.layouts[e.idx] || ""),
        WorkspacesChanged: e => { ns.workspaces = e.workspaces.sort((a, b) => a.idx - b.idx); ns._refreshTitle(); },
        WorkspaceActivated: e => {
            const out = (ns.workspaces.find(w => w.id === e.id) || {}).output || "";
            ns.switched(out);
            ns.workspaces = ns.workspaces.map(w => Object.assign({}, w, {
                is_active: w.output === out ? w.id === e.id : w.is_active,
                is_focused: e.focused ? w.id === e.id : w.is_focused }));
            ns._refreshTitle();
        },
        WorkspaceActiveWindowChanged: e => {
            const w = ns.workspaces.find(w => w.id === e.workspace_id);
            if (w) { w.active_window_id = e.active_window_id; ns._refreshTitle(); }
        },
        WindowsChanged: e => {
            const map = {};
            ns._focused = -1;
            for (const w of e.windows) {
                map[w.id] = ns._keep(w);
                if (w.is_focused) ns._focused = w.id;
            }
            ns._windows = map;
            ns._refreshTitle();
        },
        WindowOpenedOrChanged: e => {
            const w = e.window;
            ns._windows[w.id] = ns._keep(w);
            if (w.is_focused) ns._focused = w.id;
            ns._refreshTitle();
        },
        WindowClosed: e => {
            delete ns._windows[e.id];
            if (e.id === ns._focused) ns._focused = -1;
            ns._refreshTitle();
        },
        WindowFocusChanged: e => { ns._focused = e.id !== null ? e.id : -1; ns._refreshTitle(); }
    })

    Process {
        command: ["setpriv", "--pdeathsig", "TERM", "niri", "msg", "--json", "event-stream"]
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
