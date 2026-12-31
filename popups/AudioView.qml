import QtQuick
import qs.components
import qs.core

// Outputs and inputs, each with its own volume; clicking a name makes it the default
Column {
    id: av
    property var bar
    property var sys
    readonly property var info: sys.audio
    spacing: 9

    component Note: Text { font.family: Theme.fontText; color: Theme.c("#8E9AAF"); font.pixelSize: Theme.fsText }

    Repeater {
        model: [
            { kind: "sink", list: "sinks", title: Tr.t("Output"), none: Tr.t("No output device available."), on: "󰕾", off: "󰖁" },
            { kind: "source", list: "sources", title: Tr.t("Input"), none: Tr.t("No input device available."), on: "󰍬", off: "󰍭" }
        ]
        Column {
            id: group
            required property var modelData
            readonly property var devices: av.info[modelData.list] || []
            readonly property color tone: modelData.kind === "sink" ? av.bar.accentColor : av.bar.accent2Color
            width: av.width
            spacing: 9
            Text { font.family: Theme.fontText; text: group.modelData.title; color: Theme.c("#7FC8FF"); font.pixelSize: Theme.fsText; font.weight: Font.DemiBold }
            Repeater {
                model: group.devices
                Rectangle {
                    id: dev
                    required property var modelData
                    readonly property string kind: group.modelData.kind
                    width: parent.width; height: 60; radius: 10
                    color: modelData.active ? av.bar.alphaColor(group.tone, 0.18) : (pick.containsMouse ? Theme.c("#1BFFFFFF") : Theme.c("#10FFFFFF"))
                    border.width: 1
                    border.color: modelData.active ? av.bar.alphaColor(group.tone, 0.55) : Theme.c("#16FFFFFF")

                    Text {
                        font.family: Theme.fontText; x: 8; y: 9; text: dev.modelData.active ? "●" : "○"
                        color: dev.modelData.active ? group.tone : Theme.c("#6D7D92"); font.pixelSize: Theme.fsText
                    }
                    Text {
                        font.family: Theme.fontText; textFormat: Text.PlainText; x: 28; y: 9; width: parent.width - 36
                        text: dev.modelData.description; color: dev.modelData.active ? Theme.c("#FFFFFF") : Theme.c("#D4E0EC")
                        font.pixelSize: Theme.fsText; font.weight: dev.modelData.active ? Font.DemiBold : Font.Normal; elide: Text.ElideRight
                    }
                    MouseArea {
                        id: pick; width: parent.width; height: 30; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: av.sys.run(["audio-set-" + dev.kind, dev.modelData.name])
                    }

                    Row {
                        x: 8; y: 31
                        width: parent.width - 16
                        spacing: 8
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: dev.modelData.mute ? group.modelData.off : group.modelData.on
                            font.family: Theme.fontMono; font.pixelSize: Theme.fsIcon
                            color: dev.modelData.mute ? Theme.c("#FF6B7A") : Theme.c("#C9DCF0")
                            MouseArea {
                                anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor
                                onClicked: av.sys.run(["audio-toggle-" + dev.kind + "-mute", dev.modelData.name])
                            }
                        }
                        VolumeSlider {
                            width: parent.width - 70
                            value: dev.modelData.volume
                            muted: dev.modelData.mute
                            accentColor: group.tone
                            onMoved: pct => av.sys.run(["audio-set-" + dev.kind + "-vol", dev.modelData.name, String(pct)])
                        }
                        Text {
                            font.family: Theme.fontText; width: 38; horizontalAlignment: Text.AlignRight
                            anchors.verticalCenter: parent.verticalCenter; text: dev.modelData.volume + "%"; color: Theme.c("#A8B8CA")
                            font.pixelSize: Theme.fsText
                        }
                    }
                }
            }
            Note { visible: av.info.ok && group.devices.length === 0; text: group.modelData.none }
        }
    }
    Note { visible: !av.info.ok; text: av.info.error || Tr.t("Loading audio devices…") }
}
