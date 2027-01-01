import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Item {
    id: ic
    required property var bar
    implicitWidth: 680
    implicitHeight: Math.max(300, mainCol.implicitHeight + 24)

    readonly property string scripts: Quickshell.shellPath("scripts/")
    property int currentTab: 0
    property alias weatherPreview: weatherTab.previewFx
    property bool statsSeen: false
    property var stats: ({})
    property var btData: ({})

    // One clock, tied to the display, moves whichever panel is visible. It draws only as many frames as the
    // movement needs (pace), and also carries the bar's title along so that there aren't two clocks running.
    readonly property var panel: currentTab === 0 ? dashPanel : (currentTab === 1 ? mediaPanel : (currentTab === 2 ? perfPanel : weatherTab))
    readonly property bool ticking: visible && panel !== null && (currentTab !== 1 || mediaPanel.moving)
    FrameAnimation {
        property int n: 0
        property real acc: 0
        running: ic.ticking && !Theme.lean
        onRunningChanged: { n = 0; acc = 0; }
        onTriggered: {
            acc += Math.min(0.05, frameTime);
            if (++n < ic.panel.pace * Prefs.o.spinPace * (Theme.calm ? 2 : 1)) return;
            const dt = acc;
            n = 0; acc = 0;
            if (ic.bar.playing) ic.bar.tick(dt);
            ic.panel.step(dt);
        }
    }

    // In game mode the figures still follow, once a second and without any movement
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: ic.ticking && Theme.lean; onTriggered: ic.panel.step(10) }

    Process {
        command: ["python3", ic.scripts + "island_stats.py", "stream"]
        running: ic.visible && (ic.currentTab === 2 || (ic.currentTab === 0 && !ic.statsSeen))   // the Dashboard is fine with a single sample
        stdout: SplitParser {
            onRead: line => { try { ic.stats = JSON.parse(line); ic.statsSeen = true; } catch (e) {} }
        }
    }
    Process {
        id: btProc
        command: ["python3", ic.scripts + "sys_backend.py", "bt"]
        stdout: StdioCollector { onStreamFinished: { try { ic.btData = JSON.parse(this.text || "{}"); } catch (e) {} } }
    }
    Process { id: btAct; onExited: btProc.running = true }
    Timer {
        interval: 3500; repeat: true; triggeredOnStart: true
        running: ic.visible && ic.currentTab === 2
        onTriggered: if (!btProc.running) btProc.running = true
    }

    Column {
        id: mainCol
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        // Tabs
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 18
            Repeater {
                model: ["Dashboard", Tr.t("Media"), Tr.t("Performance"), Tr.t("Weather")]
                delegate: Item {
                    width: tabLbl.implicitWidth + 16
                    height: 28
                    Text {
                        font.family: Theme.fontText
                        id: tabLbl
                        anchors.centerIn: parent
                        text: modelData
                        color: ic.currentTab === index ? Theme.c("#FFFFFF") : Theme.c("#8E9AAF")
                        font.pixelSize: Theme.fsText
                        font.weight: ic.currentTab === index ? Font.DemiBold : Font.Normal
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: tabLbl.implicitWidth + 8
                        height: 2
                        radius: 1
                        color: ic.currentTab === index ? bar.accentColor : "transparent"
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ic.currentTab = index
                    }
                }
            }
        }

        Row {
            id: spies
            visible: ic.bar.privacy.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 22
            Repeater {
                model: ic.bar.privacy
                Row {
                    id: use
                    required property var modelData
                    spacing: 8
                    Text { text: Privacy.icons[use.modelData.kind]; color: Privacy.colours[use.modelData.kind]; font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        width: Math.min(implicitWidth, 600 / ic.bar.privacy.length - 36)
                        text: Privacy.line(use.modelData); textFormat: Text.PlainText; elide: Text.ElideRight
                        color: Theme.textPrimary; font.family: Theme.fontText; font.pixelSize: Theme.fsText; anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }

        DashboardPanel {
            id: dashPanel
            visible: ic.currentTab === 0
            active: ic.visible && ic.currentTab === 0
            bar: ic.bar
            stats: ic.stats
            width: parent.width
        }
        MediaPanel {
            id: mediaPanel
            visible: ic.currentTab === 1
            active: ic.visible && ic.currentTab === 1
            bar: ic.bar
            width: parent.width
        }
        PerfPanel {
            id: perfPanel
            visible: ic.currentTab === 2
            active: ic.visible && ic.currentTab === 2
            bar: ic.bar
            stats: ic.stats
            btData: ic.btData
            width: parent.width
            onBtAction: (cmd, mac) => { if (btAct.running) return; btAct.command = ["python3", ic.scripts + "sys_backend.py", cmd, mac]; btAct.running = true; }
        }
        WeatherTab {
            id: weatherTab
            bar: ic.bar
            visible: ic.currentTab === 3
            active: ic.visible && ic.currentTab === 3
            width: parent.width
        }
    }
}
