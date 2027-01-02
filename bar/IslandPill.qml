import QtQuick
import qs.components
import qs.core

// The closed island: visualiser or star, clock, title of the focused window
Item {
    id: ip
    property var bar
    property var island
    readonly property bool hovered: zoneHover.hovered
    readonly property real closedW: Math.max(108, core.implicitWidth + recording.width + bar.fit.title + 32)

    // --- For BarFit: how wide it is without the title, and the title itself ---
    readonly property real titleW: title.fullW
    readonly property real titleGrow: title.grow
    readonly property real bareNow: core.implicitWidth + recording.width + 32
    function bareAt(d) { return Math.max(108, core.implicitWidth - timeBox.width + Math.ceil(metrics.advanceWidth(bar.timeAt(d))) + recording.width + 32); }
    FontMetrics { id: metrics; font: time.font }

    readonly property var vizLevels: viz.shown
    function step(dt) { viz.step(dt); }

    height: bar.barH
    // While open it listens across the full width of the island, leaving no gap between bar and panel
    width: bar.expanded ? Math.max(pill.width, island.shape.dw) : pill.width
    HoverHandler { id: zoneHover }

    CapsuleGlass {
        id: pill
        bar: ip.bar
        hot: ma.containsMouse || ip.bar.expanded
        pulse: ip.bar.wsPulse
        rest: ip.closedW
        anchors.centerIn: parent
        height: 28
        width: Math.max(108, row.implicitWidth + 32)       // follows the title as it folds away

        Row {
            id: row
            anchors.centerIn: parent
            Row {
                id: core
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Item {
                    width: viz.live ? viz.implicitWidth : star.implicitWidth
                    height: 18
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on width { NumberAnimation { duration: Theme.ms(300); easing.type: Easing.OutCubic } }
                    Text {
                        font.family: Theme.fontText
                        id: star
                        anchors.centerIn: parent
                        text: "✦"; color: ip.bar.accentColor; font.pixelSize: Theme.fsText
                        opacity: viz.live ? 0 : 1
                        Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }
                    }
                    SawariBars {
                        id: viz
                        anchors.centerIn: parent
                        width: implicitWidth; height: implicitHeight
                        active: ip.bar.playing && Prefs.o.viz && !ip.bar.covered && !Theme.lean
                        c1: ip.bar.accentColor
                        c2: ip.bar.accent2Color
                        opacity: live ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }
                    }
                }
                Item {
                    id: timeBox
                    width: time.implicitWidth; height: time.implicitHeight
                    clip: width < time.implicitWidth
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on width { enabled: Prefs.o.clockDate; NumberAnimation { duration: Theme.ms(300); easing.type: Easing.InOutQuad } }
                    Text {
                        id: time
                        anchors.right: parent.right
                        text: ip.bar.timeAt(ip.bar.fit.date)
                        color: Theme.c("#E6F4FF"); font.family: Theme.fontText; font.features: Theme.tnum; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                    }
                }
                Row {
                    visible: Countdown.active
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    OrbitDot { anchors.verticalCenter: parent.verticalCenter; bar: ip.bar; part: Countdown.part; still: Countdown.paused }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Countdown.text; color: ip.bar.accentColor; opacity: Countdown.paused ? 0.6 : 1
                        font.family: Theme.fontText; font.features: Theme.tnum; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold
                    }
                }
                Row {
                    visible: ip.bar.privacy.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Repeater {
                        model: ip.bar.privacy
                        Rectangle { required property var modelData; width: 8; height: 8; radius: 4; color: Privacy.colours[modelData.kind] }
                    }
                }
            }

            Loader {
                id: recording
                active: Boolean(ip.bar.recorder?.active)
                visible: active
                width: item ? item.implicitWidth + 14 : 0
                height: 20
                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: Item {
                    implicitWidth: label.implicitWidth
                    RecordLabel { id: label; x: 14; anchors.verticalCenter: parent.verticalCenter; bar: ip.bar }
                }
            }

            Item {
                id: title
                property string text: ""
                // Where hovering doesn't open the island, which says it all, the capsule itself tells who it is
                readonly property string spied: ma.containsMouse && !Prefs.o.islandHover ? ip.bar.privacy.map(Privacy.line).join("  •  ") : ""
                readonly property string wanted: spied !== "" ? spied : Prefs.o.barTitle && !recording.active ? ip.bar.activeWindowTitle : ""
                readonly property real fullW: wanted !== "" ? Math.min(spied ? 460 : 300, Math.ceil(dot.implicitWidth + titleRow.spacing + words.implicitWidth) + 8) : 0
                onWantedChanged: if (wanted !== "") text = wanted.length > (spied ? 60 : 30) ? wanted.substring(0, spied ? 60 : 30) + "…" : wanted
                Component.onCompleted: wantedChanged()
                // What there is room for. The text is cut to that; closing, it folds away as it is.
                property real last: 0
                readonly property real fitting: ip.bar.fit.title
                onFittingChanged: if (fitting > 0) last = fitting
                property real grow: ip.island.wanted ? 0 : fitting
                width: ip.bar.fit.titleNow
                height: 20
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                opacity: Math.max(0, Math.min(1, width / Math.max(1, last) * 1.25 - 0.25))
                Behavior on grow { NumberAnimation { duration: Theme.ms(420 * Prefs.timeK); easing.type: Easing.InOutQuad } }
                Row {
                    id: titleRow
                    x: 8; spacing: 8
                    anchors.verticalCenter: parent.verticalCenter
                    Text { id: dot; font.family: Theme.fontText; text: "•"; color: Theme.textMuted; font.pixelSize: Theme.fsText }
                    Text { id: words; font.family: Theme.fontText; textFormat: Text.PlainText; text: title.text; width: Math.min(implicitWidth, Math.max(0, title.last - 8 - titleRow.spacing - dot.implicitWidth)); elide: Text.ElideRight; color: Theme.textPrimary; font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
                }
            }
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: ip.bar.expandRequested(Prefs.o.islandHover || !ip.bar.expanded) }
    }
}
