import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.core

// Notification server and history. The list lives in the user's runtime directory (memory only),
// where the lock screen reads it too. What the shell posts itself (screenshots) is also kept on disk,
// so it stays until it's thrown away, even across restarts of the computer.
Scope {
    id: st
    property var history: []            // newest first
    property string activeKey: ""       // the one currently shown in the island
    signal arrived(var item, bool critical, bool quiet)
    signal withdrawn()                  // the one on screen is gone

    FileView {
        id: file
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/milkyway-notifs.json"
        blockLoading: true
        printErrors: false
    }
    FileView {
        id: keptFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/milkyway-shell/notifs.json"
        blockLoading: true
        printErrors: false
    }
    property string keptText: "[]"
    Component.onCompleted: {
        try { st.history = JSON.parse(file.text() || "[]").map(x => x.key ? x : Object.assign({ gen: -1, icon: "" }, x, { key: x.time + "-" + x.id })); } catch (e) { st.history = []; }
        // Only the first start after logging in has something to add from the disk
        try {
            st.keptText = keptFile.text() || "[]";
            const more = JSON.parse(st.keptText).filter(k => !st.history.some(x => x.key === k.key));
            if (more.length) st.save(st.history.concat(more).sort((a, b) => b.time - a.time));
        } catch (e) { st.keptText = ""; }
    }
    function save(list) {
        st.history = list;
        file.setText(JSON.stringify(list));
        const kept = JSON.stringify(list.filter(x => x.keep));
        if (kept !== st.keptText) { st.keptText = kept; keptFile.setText(kept); }
    }
    // The newest 100, but never drop one that has to stay
    function trim(list) { let n = 0; return list.filter(x => x.keep || ++n <= 100); }

    // A message of the shell itself. There's no sender behind it that could take it back.
    // Its icon is a character of the icon font; everybody else's is the address of a picture.
    // With the file of a picture it can be drawn on from there.
    property int _posted: 0
    signal drawRequested(string file)
    // The end of the timer offers to go on. Only the last one matters, and it isn't kept after logging out.
    function post(app, summary, body, icon, urgent, picture, timer) {
        const now = Date.now();
        const item = { key: now + "-shell" + (++st._posted), id: -1, gen: -1, keep: true, app: app, summary: summary, body: body, icon: icon, time: now };
        if (picture) item.picture = picture;
        if (timer) { item.timer = timer; item.keep = false; }
        st.save(st.trim([item].concat(timer ? st.history.filter(x => !x.timer) : st.history)));
        st.activeKey = item.key;
        st.arrived(item, Boolean(urgent), false);
    }

    function iconOf(n) {
        let i = String(n.appIcon || "");
        if (i === "") {
            try { const e = DesktopEntries.heuristicLookup(n.desktopEntry || n.appName); i = e ? e.icon : ""; } catch (err) {}
        }
        if (i === "") return "";
        return i.startsWith("file:") || i.startsWith("image:") ? i : AppIcons.of(i);
    }
    // Keys stay unique across restarts. The live object can only be found again within the same process.
    function remember(n) {
        // Out with the markup, then its escaped characters back to themselves; whatever shows these texts takes them as plain text
        const marks = { lt: "<", gt: ">", quot: "\"", apos: "'", "#39": "'", amp: "&" };
        const clean = t => String(t || "").replace(/<[^>]*>/g, "").replace(/&(lt|gt|quot|apos|#39|amp);/g, (m, k) => marks[k]).slice(0, 600);
        const now = Date.now(), gen = Quickshell.processId;
        const item = { key: now + "-" + n.id, id: n.id, gen: gen, app: clean(n.appName) || Tr.t("System"), summary: clean(n.summary), body: clean(n.body), icon: st.iconOf(n), time: now };
        st.save(st.trim([item].concat(st.history.filter(x => !(x.id === n.id && x.gen === gen)))));
        // What has fallen off the end of the list is let go of as well
        const ids = new Set(st.history.filter(x => x.gen === gen).map(x => x.id));
        for (const old of Array.from(server.trackedNotifications.values)) if (!ids.has(old.id)) old.expire();
        return item;
    }
    function live(key) {
        const item = st.history.find(x => x.key === key);
        return item && item.gen === Quickshell.processId ? server.trackedNotifications.values.find(n => n.id === item.id) || null : null;
    }
    function remove(key) {
        const n = st.live(key);
        st.save(st.history.filter(x => x.key !== key));
        if (st.activeKey === key) st.withdrawn();
        if (n) n.dismiss();
    }
    function removeGroup(app) {
        const gone = st.history.filter(x => x.app === app), live = gone.map(x => st.live(x.key));
        st.save(st.history.filter(x => x.app !== app));
        if (gone.some(x => x.key === st.activeKey)) st.withdrawn();
        for (const n of live) if (n) n.dismiss();
    }
    function clear() {
        st.save([]);
        st.withdrawn();
        for (const n of Array.from(server.trackedNotifications.values)) n.dismiss();
    }
    // Lets the sender open whatever the notification was about, if it supports that
    function activate(key) {
        const n = st.live(key), a = n ? n.actions.find(x => x.identifier === "default") : null;
        if (!a) return false;
        a.invoke();
        return true;
    }

    // What else the sender offers to do. Nothing once it has gone, or has taken the message back.
    function buttons(key) {
        const own = st.history.find(x => x.key === key);
        if (own && own.picture) return [{ text: Tr.t("Draw"), picture: own.picture }];
        if (own && own.timer) return [{ text: Tr.t("Again"), mins: own.timer / 60 }, { text: "+" + Tr.f("%1 min", 5), mins: 5 }];
        const n = st.live(key);
        return n ? n.actions.filter(a => a.identifier !== "default" && a.text.trim() !== "").slice(0, 6) : [];
    }
    function press(action) {
        if (action && action.picture) st.drawRequested(action.picture);
        else if (action && action.mins) { Countdown.start(action.mins); st.save(st.history.filter(x => !x.timer)); }
        else if (action) action.invoke();
        st.withdrawn();
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        actionsSupported: true
        onNotification: n => {
            n.tracked = true;
            if (n.lastGeneration) return;       // survivors of a reload shouldn't pop up again
            // No sound for what isn't important, for what makes its own, and for a message that keeps being replaced (progress)
            const old = st.history.find(x => x.id === n.id && x.gen === Quickshell.processId);
            const quiet = n.urgency === NotificationUrgency.Low || Boolean(n.hints["suppress-sound"]) || (old !== undefined && Date.now() - old.time < 5000);
            const item = st.remember(n);
            st.activeKey = item.key;
            st.arrived(item, n.urgency === NotificationUrgency.Critical, quiet);
        }
    }
}
