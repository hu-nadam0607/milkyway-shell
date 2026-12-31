import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.core

// Which login screen the computer starts with. Switching asks for the password, and counts from the next start.
Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    property var now: null              // scripts/greeter.py state
    property string note: ""
    property bool changed: false
    readonly property bool busy: change.running || !now
    readonly property bool able: now !== null && now.why === ""
    spacing: 9

    component Say: Text { width: pg.width; leftPadding: 14; rightPadding: 14; wrapMode: Text.Wrap; textFormat: Text.PlainText; font.family: Theme.fontText; font.pixelSize: Theme.fsText; color: Theme.c("#C6D3E2") }

    Process {
        id: ask
        running: true
        command: ["python3", Quickshell.shellPath("scripts/greeter.py"), "state", Prefs.o.lang]
        stdout: StdioCollector { onStreamFinished: { try { pg.now = JSON.parse(this.text); } catch (e) {} } }
    }
    Process {
        id: change
        property string what: ""
        command: ["pkexec", Quickshell.shellPath("scripts/greeter-setup.sh"), what, Prefs.o.lang]
        stderr: StdioCollector { id: said }
        onExited: code => {
            pg.changed = pg.changed || code === 0;
            // 126 and 127: no password was given
            pg.note = code === 0 ? "" : code === 126 || code === 127 ? Tr.t("Nothing was changed.") : said.text.trim().split("\n").pop();
            Quickshell.execDetached([Quickshell.shellPath("bin/milkyway"), "greeterChanged"]);
            ask.running = true;
        }
    }
    function turn(what) { if (pg.busy) return; note = ""; change.what = what; change.running = true; }

    SetRow {
        id: main
        bar: pg.bar; icon: "󰍂"; title: Tr.t("Login screen of the shell")
        on: pg.now !== null && pg.now.on
        sub: change.running ? Tr.t("Waiting for the password…") : !pg.now ? "…" : pg.now.on ? Tr.t("In the look of the lock screen, with your wallpaper") : Tr.f("Now: %1", pg.now.next || Tr.t("logging in as text"))
        clickable: !pg.busy && (on || pg.able)
        onClicked: pg.turn(on ? "off" : "on")
        Toggle { anchors.verticalCenter: parent.verticalCenter; visible: main.on || pg.able; bar: pg.bar; on: main.on; onToggled: pg.turn(main.on ? "off" : "on") }
    }
    SetRow {
        visible: pg.now !== null && pg.now.old
        bar: pg.bar; icon: "󰚰"; title: Tr.t("It has a new version"); sub: Tr.t("The login screen runs from a copy of its own"); on: true
        PillButton { anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; main: true; text: Tr.t("Renew"); onClicked: pg.turn("on") }
    }
    SetRow {
        bar: pg.bar; icon: "󰈈"; title: Tr.t("Try it in a window"); sub: Tr.t("Nothing is changed by it")
        PillButton { anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; text: Tr.t("Show"); onClicked: Quickshell.execDetached([Quickshell.shellPath("bin/milkyway"), "greeter"]) }
    }
    Say { visible: text !== ""; text: pg.note || (pg.now && !pg.now.on ? pg.now.why : ""); color: Theme.c("#FFB86B") }
    Say { visible: pg.changed; text: Tr.t("It counts from the next start. Restart the computer yourself when it suits you."); color: pg.bar.accentColor }

    SetHead { bar: pg.bar; text: Tr.t("Good to know") }
    Say { text: Tr.t("Before you switch it on, check that you can log in as text: Ctrl+Alt+F3, name, password, then exit. Ctrl+Alt+F1 or F2 brings you back.") }
    Say { text: pg.now && pg.now.on ? (pg.now.back ? Tr.f("Should it fail three times, %1 starts by itself; it is still installed.", pg.now.back) : Tr.t("Should it fail three times, you can log in as text.")) : Tr.t("The login screen you have now stays installed, and comes back by itself should ours fail.") }
    Say { text: Tr.t("By hand, also from the text console: sudo milkyway-greeter-off") }
}
