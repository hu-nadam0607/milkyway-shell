import QtQuick
import Quickshell.Bluetooth
import qs.components
import qs.core

// Performance: three orbital gauges (CPU, GPU, RAM) with the exact device names; network, disks, Bluetooth and fans below
Column {
    id: pp
    property var bar
    property bool active: false
    property var stats: ({})
    property var btData: ({})
    property var histDown: []
    property var histUp: []
    property var spins: [0, 0, 0]
    signal btAction(string cmd, string mac)
    spacing: 8

    onStatsChanged: {
        if (!pp.active) return;
        pp.histDown = pp.histDown.slice(-39).concat(stats.downKbps || 0);
        pp.histUp = pp.histUp.slice(-39).concat(stats.upKbps || 0);
        net.requestPaint();
    }
    // The island provides the clock. Values glide to each new reading, the nebula turns faster
    // the higher the load, and the fans spin in proportion to their real speed.
    property var vals: [0, 0, 0, 0]       // CPU, GPU, RAM, video memory
    property var fanAngles: [0, 0, 0]
    property bool gliding: false
    readonly property int pace: gliding ? 1 : 2
    onActiveChanged: if (active) vals = [0, 0, 0, 0]
    function step(dt) {
        const s = pp.stats, g = s.gpu, k = 1 - Math.exp(-dt * 3.4), f = s.fans || [];
        const want = [(s.cpu || 0) / 100, g ? g.busy / 100 : 0, (s.memPct || 0) / 100, g && g.vramTotal ? g.vramUsed / g.vramTotal : 0];
        pp.gliding = want.some((w, i) => Math.abs(w - pp.vals[i]) > 0.012);
        pp.vals = pp.vals.map((v, i) => v + (want[i] - v) * k);
        if (Theme.lean) return;
        pp.spins = pp.spins.map((a, i) => (a + dt * (0.09 + pp.vals[i] * 0.9)) % 6.2831853);
        pp.fanAngles = pp.fanAngles.map((a, i) => (a + dt * (f[i] ? f[i].rpm : 0) * 0.14) % 360);
    }
    function speed(k) { return k >= 1024 ? (k / 1024).toFixed(1) + " MB/s" : Math.round(k) + " KB/s"; }

    Row {
        spacing: 8
        Repeater {
            model: ["CPU", "VGA", "RAM"]
            Card {
                id: g
                required property string modelData
                required property int index
                readonly property var s: pp.stats
                readonly property var gpu: s.gpu || null
                readonly property int pct: index === 0 ? (s.cpu || 0) : (index === 1 ? (gpu ? gpu.busy : 0) : (s.memPct || 0))
                width: (pp.width - 16) / 3; height: 164
                OrbitGauge {
                    id: ring
                    bar: pp.bar
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 5; width: 108
                    p1: pp.vals[g.index]
                    p2: g.index === 1 && g.gpu && g.gpu.vramTotal ? pp.vals[3] : -1      // inner orbit: video memory
                    spin: pp.spins[g.index]
                }
                Column {
                    anchors.centerIn: ring
                    spacing: -3
                    Text {
                        font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; text: g.pct + "%"; color: Theme.c("#FFFFFF")
                        font.pixelSize: Theme.fsDisplay; font.weight: Font.Bold
                    }
                    Text {
                        font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter; text: g.modelData; color: pp.bar.accentColor
                        font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                    }
                }
                Text {
                    font.family: Theme.fontText
                    anchors.bottom: detail.top; anchors.bottomMargin: 1
                    width: parent.width - 16; x: 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                    text: (g.index === 0 ? g.s.cpuName : (g.index === 1 ? (g.gpu ? g.gpu.name : Tr.t("No data")) : g.s.ramName)) || "…"
                    color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText; font.weight: Font.Medium
                }
                Text {
                    font.family: Theme.fontText
                    id: detail
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                    width: parent.width - 16; x: 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                    text: g.index === 0 ? [g.s.cpuTemp ? g.s.cpuTemp + "°C" : "", g.s.cpuCores ? g.s.cpuCores + Tr.t(" threads") : ""].filter(x => x).join("  •  ")
                        : g.index === 1 ? (g.gpu ? [g.gpu.temp ? g.gpu.temp + "°C" : "", g.gpu.vramTotal ? g.gpu.vramUsed.toFixed(1) + " / " + g.gpu.vramTotal.toFixed(0) + " GB" : "", g.gpu.watts ? g.gpu.watts + " W" : ""].filter(x => x).join("  •  ") : "")
                        : [(g.s.memUsedGb || 0) + " / " + (g.s.memTotalGb || 0) + " GB", g.s.ramKind || ""].filter(x => x).join("  •  ")
                    color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText
                }
            }
        }
    }

    Row {
        spacing: 8
        Card {
            width: (pp.width - 8) / 2; height: 106
            Text { font.family: Theme.fontText; x: 10; y: 8; text: "↓ " + pp.speed(pp.stats.downKbps || 0); color: pp.bar.accentColor; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
            Text {
                font.family: Theme.fontText; anchors.right: parent.right; anchors.rightMargin: 10; y: 8; text: "↑ " + pp.speed(pp.stats.upKbps || 0)
                color: pp.bar.accent2Color; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
            }
            Canvas {
                id: net
                x: 10; y: 32; width: parent.width - 20; height: 66
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const top = Math.max(10, ...pp.histDown, ...pp.histUp);
                    const draw = (arr, c) => {
                        if (arr.length < 2) return;
                        const X = i => 4 + (width - 10) * (40 - arr.length + i) / 39, Y = v => height - 4 - (v / top) * (height - 12);
                        ctx.beginPath();
                        arr.forEach((v, i) => i ? ctx.lineTo(X(i), Y(v)) : ctx.moveTo(X(i), Y(v)));
                        ctx.strokeStyle = pp.bar.cssRgba(c, 1); ctx.lineWidth = 1.6; ctx.stroke();
                        ctx.lineTo(X(arr.length - 1), height); ctx.lineTo(X(0), height); ctx.closePath();
                        const g = ctx.createLinearGradient(0, 0, 0, height);
                        g.addColorStop(0, pp.bar.cssRgba(c, 0.30)); g.addColorStop(1, pp.bar.cssRgba(c, 0.0));
                        ctx.fillStyle = g; ctx.fill();
                        // Comet head on the latest value
                        const hx = X(arr.length - 1), hy = Y(arr[arr.length - 1]);
                        ctx.beginPath(); ctx.arc(hx, hy, 4.5, 0, 6.3); ctx.fillStyle = pp.bar.cssRgba(c, 0.35); ctx.fill();
                        ctx.beginPath(); ctx.arc(hx, hy, 2, 0, 6.3); ctx.fillStyle = Theme.c("#FFFFFF"); ctx.fill();
                    };
                    draw(pp.histDown, pp.bar.accentColor);
                    draw(pp.histUp, pp.bar.accent2Color);
                }
            }
        }
        Card {
            width: (pp.width - 8) / 2; height: 106
            Column {
                x: 10; y: 7; width: parent.width - 20; spacing: 2
                Text { font.family: Theme.fontText; text: Tr.t("Disks"); color: pp.bar.accentColor; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
                Repeater {
                    model: (pp.stats.disks || []).slice(0, 4)
                    Item {
                        id: dk
                        required property var modelData
                        width: parent.width; height: 17
                        Text {
                            font.family: Theme.fontText; width: 120; anchors.verticalCenter: parent.verticalCenter
                            text: dk.modelData.kind + " " + dk.modelData.name; color: Theme.c("#D0D8E0"); font.pixelSize: Theme.fsText
                            elide: Text.ElideRight
                        }
                        Item {
                            x: 126; width: parent.width - 126 - 84; height: parent.height
                            Rectangle { width: parent.width; height: 2; radius: 1; anchors.verticalCenter: parent.verticalCenter; color: Theme.c("#26FFFFFF") }
                            Rectangle {
                                id: tail
                                width: parent.width * dk.modelData.pct / 100; height: 4; radius: 2; anchors.verticalCenter: parent.verticalCenter
                                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: pp.bar.alphaColor(pp.bar.accentColor, 0.15) } GradientStop { position: 1; color: dk.modelData.pct > 90 ? Theme.c("#FF6B7A") : pp.bar.accent2Color } }
                            }
                            Rectangle { x: tail.width - 4; width: 8; height: 8; radius: 4; color: Theme.c("#FFFFFF"); anchors.verticalCenter: parent.verticalCenter }
                        }
                        Text {
                            font.family: Theme.fontText; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                            text: pp.gb(dk.modelData.freeGb) + Tr.t(" free"); color: Theme.c("#9FB2C6"); font.pixelSize: Theme.fsText
                        }
                    }
                }
            }
        }
    }
    function gb(v) { return v >= 1000 ? (v / 1024).toFixed(1) + " T" : Math.round(v) + " G"; }

    Row {
        spacing: 8
        Card {
            width: (pp.width - 8) / 2; height: 100
            Column {
                x: 10; y: 7; width: parent.width - 20; spacing: 2
                Text { font.family: Theme.fontText; text: "Bluetooth"; color: pp.bar.accentColor; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
                Text {
                    font.family: Theme.fontText; visible: ((pp.btData.connected || []).length + (pp.btData.paired || []).length) === 0
                    text: Tr.t("No paired devices"); color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText
                }
                Repeater {
                    model: (pp.btData.connected || []).concat(pp.btData.paired || []).slice(0, 3)
                    Rectangle {
                        id: bt
                        required property var modelData
                        readonly property var dev: modelData.connected ? (Bluetooth.devices.values.find(d => d.address.toUpperCase() === modelData.mac) || null) : null
                        readonly property int pct: dev && dev.batteryAvailable ? Math.round(dev.battery * 100) : -1
                        width: parent.width; height: 22; radius: 11
                        color: btMa.containsMouse ? Theme.c("#26FFFFFF") : (modelData.connected ? pp.bar.alphaColor(pp.bar.accentColor, 0.22) : Theme.c("#10FFFFFF"))
                        Text {
                            id: bi; x: 9; width: 20; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
                            text: pp.bar.bt.glyph(bt.modelData.icon); font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon
                            color: bt.modelData.connected ? pp.bar.accentColor : Theme.c("#8E9AAF")
                        }
                        Text {
                            font.family: Theme.fontText; textFormat: Text.PlainText; anchors.left: bi.right; anchors.leftMargin: 7
                            anchors.right: bs.left; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; text: bt.modelData.name
                            color: Theme.c("#EAF2FB"); font.pixelSize: Theme.fsText; elide: Text.ElideRight
                        }
                        Row {
                            id: bs
                            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                            Text {
                                visible: bt.pct >= 0; text: Theme.batteryIcon(bt.pct); font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon
                                color: Theme.batteryColor(bt.pct); anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                font.family: Theme.fontText; anchors.verticalCenter: parent.verticalCenter
                                text: bt.pct >= 0 ? bt.pct + "%" : (bt.modelData.connected ? Tr.t("Connected") : Tr.t("Paired"))
                                color: bt.modelData.connected ? Theme.c("#7BE0A0") : Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText
                            }
                        }
                        MouseArea {
                            id: btMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: pp.btAction(bt.modelData.connected ? "bt-disconnect" : "bt-connect", bt.modelData.mac)
                        }
                    }
                }
            }
        }
        Card {
            width: (pp.width - 8) / 2; height: 100
            Column {
                x: 10; y: 8; width: parent.width - 20; spacing: 2
                Text { font.family: Theme.fontText; text: Tr.t("Fans"); color: pp.bar.accentColor; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
                Text { font.family: Theme.fontText; visible: (pp.stats.fans || []).length === 0; text: Tr.t("None are spinning now"); color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }
                Repeater {
                    model: (pp.stats.fans || []).slice(0, 3).length      // just the count: the rows stay and only their values change every second
                    Item {
                        id: fan
                        required property int index
                        readonly property var f: (pp.stats.fans || [])[index] || ({ name: "", rpm: 0 })
                        width: parent.width; height: 18
                        Text {
                            anchors.verticalCenter: parent.verticalCenter; text: "󰈐"; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon
                            color: pp.bar.accent2Color; rotation: pp.fanAngles[fan.index]
                        }
                        Text {
                            font.family: Theme.fontText; x: 24; width: parent.width - 110; anchors.verticalCenter: parent.verticalCenter
                            text: fan.f.name; color: Theme.c("#D0D8E0"); font.pixelSize: Theme.fsText; elide: Text.ElideRight
                        }
                        Text {
                            font.family: Theme.fontText; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                            text: fan.f.rpm + " RPM"; color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
}
