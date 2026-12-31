import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.core
import "screens.js" as Calc

// Monitor page: the changes are collected here and tried out together (services/ScreenSetup.qml)
Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    spacing: 9

    property var base: []                // as Niri has them now
    property var list: []                // as they would be
    property string selected: ""
    readonly property var cur: list.find(o => o.name === selected) || null
    readonly property var pending: Calc.changes(base, list)
    readonly property bool dirty: Object.keys(pending).length > 0
    readonly property bool several: list.length > 1
    readonly property int onCount: list.filter(o => o.on).length

    Process {
        id: load
        running: true
        command: ["python3", Quickshell.shellPath("scripts/screens.py"), "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                let l = [];
                try { l = JSON.parse(this.text); } catch (e) {}
                pg.base = l;
                pg.list = l;
                if (!l.some(o => o.name === pg.selected)) pg.selected = l.some(o => o.name === pg.bar.output) ? pg.bar.output : (l.length > 0 ? l[0].name : "");
            }
        }
    }
    Connections { target: Quickshell; function onScreensChanged() { load.running = true; } }
    Component.onCompleted: Bright.look()

    // Changes one screen; the others make room if its size on the desktop is different now
    function put(change) {
        const was = pg.cur, l = pg.list.map(o => o.name === was.name ? Object.assign({}, o, change) : o);
        if (change.on === true) {        // comes back on the right-hand side
            const right = Math.max(0, ...pg.list.filter(o => o.on).map(o => Calc.box(o).x + Calc.box(o).w));
            pg.list = Calc.settle(l.map(o => o.name === was.name ? Object.assign({}, o, { x: right, y: 0 }) : o), pg.bar.output);
        } else if (change.on === false) pg.list = Calc.settle(l, pg.bar.output);
        else if (pg.several) pg.list = Calc.resized(l, was, was.name);
        else pg.list = l;
    }

    ScreenMap {
        width: parent.width
        bar: pg.bar
        list: pg.list
        selected: pg.selected
        onChosen: name => pg.selected = name
        onMoved: (name, x, y) => {
            const o = pg.list.find(s => s.name === name), b = Calc.box(o);
            const p = Calc.snap({ x: x, y: y, w: b.w, h: b.h }, pg.list.filter(s => s.on && s.name !== name).map(Calc.box));
            pg.list = Calc.settle(pg.list.map(s => s.name === name ? Object.assign({}, s, { x: p.x, y: p.y }) : s), name);
        }
    }

    SetRow {
        bar: pg.bar; icon: pg.dirty ? "󰏫" : "󰄬"; on: pg.dirty
        title: pg.dirty ? Tr.t("The changes haven't been applied yet") : Tr.t("No changes")
        sub: pg.dirty ? Tr.t("After applying you have 15 seconds to decide") : (pg.onCount > 1 ? Tr.t("Drag the screens to where they stand on your desk") : "")
        PillButton { visible: pg.dirty; anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; text: Tr.t("Discard"); onClicked: pg.list = pg.base }
        PillButton {
            visible: pg.dirty; anchors.verticalCenter: parent.verticalCenter; bar: pg.bar; main: true
            text: pg.bar.screenSetup.busy ? Tr.t("Applying…") : Tr.t("Apply")
            onClicked: pg.bar.screenSetup.tryOut(pg.pending)
        }
    }

    // Screens that are off have no place on the map
    Row {
        visible: pg.several && pg.onCount < pg.list.length
        spacing: 7
        Text { font.family: Theme.fontText; anchors.verticalCenter: parent.verticalCenter; text: Tr.t("Switched off") + ":"; color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText }
        Repeater {
            model: pg.list.filter(o => !o.on)
            PillButton { required property var modelData; bar: pg.bar; text: modelData.name; lit: pg.selected === modelData.name; onClicked: pg.selected = modelData.name }
        }
    }

    Text {
        font.family: Theme.fontText; visible: pg.list.length === 0 && !load.running; text: Tr.t("Could not get the details of the screens.")
        color: Theme.c("#FFD166"); font.pixelSize: Theme.fsText
    }

    Loader {
        width: parent.width
        active: pg.cur !== null
        sourceComponent: Column {
            spacing: 9
            SetHead { bar: pg.bar; text: pg.cur.name + (pg.cur.title !== "" ? "  •  " + pg.cur.title : "") }

            SetRow {
                id: light
                readonly property var info: Bright.of(pg.cur.name)
                readonly property bool can: info !== null && info.why === ""
                visible: pg.cur.on && info !== null
                bar: pg.bar; icon: Bright.icon(can ? Bright.levels[pg.cur.name] : 100); title: Tr.t("Brightness"); on: can
                sub: can ? Tr.t("Applies at once") : Bright.reason(info)
                VolumeSlider {
                    visible: light.can; width: 210; anchors.verticalCenter: parent.verticalCenter
                    maxValue: 100; value: light.can ? Bright.levels[pg.cur.name] : 0; accentColor: pg.bar.accentColor
                    onMoved: pct => Bright.set(pg.cur.name, pct)
                }
                Text {
                    font.family: Theme.fontText; visible: light.can; width: 58; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight
                    text: Bright.levels[pg.cur.name] + "%"; color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText
                }
            }
            SetRow {
                visible: pg.several && pg.cur.on
                readonly property bool val: pg.bar.output === pg.cur.name
                function pick() { if (!val && pg.base.some(o => o.name === pg.cur.name && o.on)) Prefs.o.mainScreen = pg.cur.name; }
                bar: pg.bar; icon: "󰓎"; title: Tr.t("Main screen"); sub: Tr.t("Panels and notifications open here; switches at once"); on: val; clickable: !val
                onClicked: pick()
                Toggle { bar: pg.bar; on: parent.parent.val; anchors.verticalCenter: parent.verticalCenter; onToggled: parent.parent.pick() }
            }
            SetRow {
                visible: pg.several
                readonly property bool last: pg.cur.on && pg.onCount === 1
                bar: pg.bar; icon: "󰐥"; title: Tr.t("Use this screen"); on: pg.cur.on; clickable: !last
                sub: last ? Tr.t("This is the only screen that is on") : Tr.t("When off, its part of the desktop goes too")
                onClicked: pg.put({ on: !pg.cur.on })
                Toggle { bar: pg.bar; on: pg.cur.on; anchors.verticalCenter: parent.verticalCenter; onToggled: if (!(pg.cur.on && pg.onCount === 1)) pg.put({ on: !pg.cur.on }) }
            }

            Column {
                visible: pg.cur.on
                width: parent.width
                spacing: 9
                SetFlow {
                    readonly property var m: pg.cur.modes[pg.cur.mode]
                    bar: pg.bar; icon: "󰹑"; title: Tr.t("Resolution")
                    options: Calc.sizes(pg.cur).map(s => ({ v: s.w + "x" + s.h, t: s.w + " × " + s.h + (s.best ? "  (" + Tr.t("best") + ")" : "") }))
                    value: m.w + "x" + m.h
                    onPicked: v => { if (v !== value) { const s = v.split("x"); pg.put({ mode: Calc.bestMode(pg.cur, Number(s[0]), Number(s[1])) }); } }
                }
                SetFlow {
                    bar: pg.bar; icon: "󰓅"; title: Tr.t("Refresh rate")
                    options: Calc.rates(pg.cur).map(r => ({ v: r.i, t: r.t.replace(".", Tr.comma) + " Hz" }))
                    value: pg.cur.mode
                    onPicked: v => pg.put({ mode: v })
                }
                SetFlow {
                    readonly property var steps: [1, 1.25, 1.5, 1.75, 2, 2.5, 3]
                    bar: pg.bar; icon: "󰍉"; title: Tr.t("Scale")
                    options: (steps.includes(pg.cur.scale) ? steps : steps.concat([pg.cur.scale]).sort((a, b) => a - b)).map(s => ({ v: s, t: Math.round(s * 100) + "%" }))
                    value: pg.cur.scale
                    onPicked: v => pg.put({ scale: v })
                }
                SetFlow {
                    readonly property var steps: [{ v: "normal", t: Tr.t("None") }, { v: "90", t: "90°" }, { v: "180", t: "180°" }, { v: "270", t: "270°" }]
                    bar: pg.bar; icon: "󰑵"; title: Tr.t("Rotation")
                    options: steps.some(s => s.v === pg.cur.transform) ? steps : steps.concat([{ v: pg.cur.transform, t: pg.cur.transform }])
                    value: pg.cur.transform
                    onPicked: v => pg.put({ transform: v })
                }
                SetRow {
                    visible: pg.cur.vrrOk
                    bar: pg.bar; icon: "󰓫"; title: Tr.t("Variable refresh rate"); sub: Tr.t("Smoother games on screens that can do it (VRR, FreeSync, G-Sync)"); on: pg.cur.vrr; clickable: true
                    onClicked: pg.put({ vrr: !pg.cur.vrr })
                    Toggle { bar: pg.bar; on: pg.cur.vrr; anchors.verticalCenter: parent.verticalCenter; onToggled: pg.put({ vrr: !pg.cur.vrr }) }
                }
            }
        }
    }
}
