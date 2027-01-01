import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.core

// Dashboard: orbital clock, calendar, quick buttons and a line about the system. The island calls step() to move the hands.
Column {
    id: dp
    property var bar
    property bool active: false
    property var stats: ({})
    property date now: new Date()
    property int monthOffset: 0
    readonly property date shownMonth: new Date(Number(dayKey.slice(0, 4)), Number(dayKey.slice(5, 7)) - 1 + monthOffset, 1)
    // The month is only worked out again when the day or the month changes
    readonly property string dayKey: Qt.formatDate(now, "yyyy-MM-dd")
    readonly property real minute: Math.floor(now.getTime() / 60000)
    readonly property int today: Number(dayKey.slice(8))
    readonly property var days: {
        const y = Number(dayKey.slice(0, 4)), m = Number(dayKey.slice(5, 7)) - 1 + monthOffset, out = [];
        for (let i = (new Date(y, m, 1).getDay() + 6) % 7; i > 0; i--) out.push(0);     // Monday = 0
        for (let d = 1, n = new Date(y, m + 1, 0).getDate(); d <= n; d++) out.push(d);
        return out;
    }
    spacing: 8
    onActiveChanged: { monthOffset = 0; if (active) step(0); }
    readonly property int pace: 2        // every second frame will do: even the fastest hand only covers 9 pixels a second
    property var hands: [0, 0, 0]
    property real spin: 0
    function step(dt) {
        const d = new Date(), s = d.getSeconds() + d.getMilliseconds() / 1000, m = d.getMinutes() + s / 60;
        hands = [s / 60, m / 60, (d.getHours() % 12 + m / 60) / 12];
        if (!Theme.lean) spin = (spin + dt * 0.12) % 6.2831853;
        if (d.getSeconds() !== now.getSeconds() || d.getMinutes() !== now.getMinutes()) now = d;
    }

    function uptime(boot) {
        const m = Math.max(0, Math.floor(dp.minute - boot / 60)), d = Math.floor(m / 1440), h = Math.floor(m / 60) % 24;
        return (d > 0 ? d + Tr.t(" d ") : "") + (h > 0 ? h + Tr.t(" h ") : "") + (d > 0 ? "" : m % 60 + Tr.t(" min"));
    }

    Process { id: act }

    Row {
        spacing: 8

        // From the outside in: seconds, minutes, hours
        Card {
            width: 216; height: 244
            OrbitGauge {
                id: clockRing
                bar: dp.bar
                x: 10; y: 8; width: 196
                tail: 0.8
                p1: dp.hands[0]
                p2: dp.hands[1]
                p3: dp.hands[2]
                spin: dp.spin
            }
            Column {
                anchors.centerIn: clockRing
                Text {
                    font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter
                    text: When.digits(dp.now.getHours(), dp.now.getMinutes()); color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsDisplay
                    font.weight: Font.Bold
                }
                Text {
                    font.family: Theme.fontText; anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(dp.now, "ss") + (When.half ? " " + When.sign(dp.now.getHours()) : ""); color: dp.bar.accent2Color
                    font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                }
            }
            Text {
                font.family: Theme.fontText
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom; anchors.bottomMargin: 12
                text: When.dayOnly(new Date(dp.minute * 60000))
                color: Theme.c("#C6D3E2"); font.pixelSize: Theme.fsText
            }
        }

        Card {
            width: 254; height: 244
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 10
                spacing: 4
                Item {
                    width: 230; height: 24
                    Repeater {
                        model: [-1, 1]
                        Text {
                            required property int modelData
                            x: modelData < 0 ? 8 : 230 - 8 - width
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData < 0 ? "󰅁" : "󰅂"
                            font.family: Theme.fontMono; font.pixelSize: Theme.fsIconL
                            color: mMa.containsMouse ? Theme.c("#FFFFFF") : Theme.c("#8E9AAF")
                            MouseArea { id: mMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dp.monthOffset += parent.modelData }
                        }
                    }
                    Text {
                        font.family: Theme.fontText
                        anchors.centerIn: parent
                        text: When.month(dp.shownMonth)
                        color: dp.bar.accentColor; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                        MouseArea { anchors.fill: parent; enabled: dp.monthOffset !== 0; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: dp.monthOffset = 0 }
                    }
                }
                Grid {
                    columns: 7
                    columnSpacing: 5
                    rowSpacing: 2
                    Repeater {
                        model: Tr.en ? ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"] : ["H", "K", "Sz", "Cs", "P", "Szo", "V"]
                        Text {
                            font.family: Theme.fontText; required property string modelData; required property int index; width: 28; height: 22
                            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData
                            color: index > 4 ? dp.bar.alphaColor(dp.bar.accent2Color, 0.8) : Theme.c("#7F93A9"); font.pixelSize: Theme.fsText
                            font.weight: Font.DemiBold
                        }
                    }
                    Repeater {
                        model: dp.days
                        Item {
                            id: day
                            required property int modelData
                            required property int index
                            readonly property bool isToday: dp.monthOffset === 0 && modelData === dp.today
                            width: 28; height: 26
                            // Today is a planet with a halo
                            Rectangle { visible: day.isToday; anchors.centerIn: parent; width: 28; height: 28; radius: 14; color: dp.bar.alphaColor(dp.bar.accentColor, 0.22) }
                            Rectangle {
                                visible: day.isToday; anchors.centerIn: parent; width: 23; height: 23; radius: 11.5
                                gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(dp.bar.accentColor, 1.15) } GradientStop { position: 1; color: Qt.darker(dp.bar.accentColor, 1.7) } }
                            }
                            Text {
                                font.family: Theme.fontText
                                anchors.centerIn: parent
                                text: day.modelData || ""
                                color: day.isToday ? "#FFFFFF" : (dp.monthOffset < 0 || (dp.monthOffset === 0 && day.modelData < dp.today) ? Theme.c("#6E7B88") : (day.index % 7 > 4 ? dp.bar.accent2Color : Theme.c("#D0D8E0")))
                                font.pixelSize: Theme.fsText; font.weight: day.isToday ? Font.Bold : Font.Normal
                                style: day.isToday ? Text.Raised : Text.Normal; styleColor: "#80000000"
                            }
                        }
                    }
                }
            }
        }

        // Quick buttons
        Grid {
            columns: 2
            spacing: 8
            Repeater {
                model: [
                    { id: "shot", icon: "󰹑", label: "Screenshot", cmd: "" },
                    { id: "crop", icon: "󰆞", label: Tr.t("Region"), cmd: "" },
                    { id: "night", icon: "󰖔", label: "Night Shift", cmd: "" },
                    { id: "lock", icon: "󰌾", label: "Lock Screen", cmd: "setsid -f '" + Quickshell.shellPath("lock.sh") + "' >/dev/null 2>&1" }
                ]
                Card {
                    id: qa
                    required property var modelData
                    readonly property bool lit: modelData.id === "night" && Night.on
                    width: 81; height: 118
                    color: qaMa.containsMouse ? Theme.c("#1EFFFFFF") : Theme.c("#12FFFFFF")
                    Behavior on color { ColorAnimation { duration: Theme.ms(130) } }
                    Column {
                        anchors.centerIn: parent
                        spacing: 10
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 50; height: 50; radius: 25
                            color: dp.bar.alphaColor(dp.bar.accentColor, qa.lit ? 0.6 : (qaMa.containsMouse ? 0.32 : 0.16))
                            border.width: 1
                            border.color: dp.bar.alphaColor(qaMa.containsMouse || qa.lit ? dp.bar.accent2Color : dp.bar.accentColor, qaMa.containsMouse || qa.lit ? 0.95 : 0.5)
                            scale: qaMa.pressed ? 0.93 : 1
                            Behavior on scale { NumberAnimation { duration: Theme.ms(110); easing.type: Easing.OutCubic } }
                            Text {
                                anchors.centerIn: parent; text: qa.modelData.icon; font.family: Theme.fontMono; font.pixelSize: 22
                                color: qa.lit || qaMa.containsMouse ? Theme.c("#FFFFFF") : dp.bar.accentColor
                            }
                        }
                        Text {
                            font.family: Theme.fontText; width: qa.width - 8; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 9; text: qa.modelData.label; color: Theme.c("#E2ECF7"); font.pixelSize: Theme.fsText
                        }
                    }
                    MouseArea {
                        id: qaMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (qa.modelData.id === "night") { Night.toggle(); return; }
                            if (qa.modelData.id !== "lock") { dp.bar.screenshotRequested(qa.modelData.id === "crop"); return; }
                            act.command = ["sh", "-c", qa.modelData.cmd];
                            act.running = false;
                            act.running = true;
                        }
                    }
                }
            }
        }
    }

    TimerCard { bar: dp.bar; width: parent.width }

    Card {
        width: parent.width; height: 40
        Row {
            anchors.centerIn: parent
            spacing: 22
            Repeater {
                model: [
                    { icon: "󰣇", text: dp.stats.os || "" },
                    { icon: "󰕮", text: (dp.stats.wm || "") + " • Wayland" },
                    { icon: "󰆍", text: (dp.stats.terminal || "") + " • " + (dp.stats.shell || "") },
                    { icon: "✦", text: "milkyway-shell" },
                    { icon: "󰔟", text: dp.stats.boot ? dp.uptime(dp.stats.boot) : "…" }
                ]
                Row {
                    required property var modelData
                    spacing: 7
                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.icon; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; color: dp.bar.accentColor }
                    Text { font.family: Theme.fontText; anchors.verticalCenter: parent.verticalCenter; text: modelData.text; color: Theme.c("#D0D8E0"); font.pixelSize: Theme.fsText }
                }
            }
        }
    }
}
