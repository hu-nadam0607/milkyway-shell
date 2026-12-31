import QtQuick
import qs.components
import qs.core

// The settings of a Schedule: on or off, and its two times
Column {
    id: st
    property var bar
    property string name: ""                    // "night", "dnd"
    property var icons: ["󰖔", "󰖙"]              // for the time it goes on, and off
    readonly property bool on: Prefs.o[name + "Auto"]
    width: parent ? parent.width : 0
    spacing: 9

    SetSwitch { bar: st.bar; key: st.name + "Auto"; icon: "󰔛"; title: Tr.t("Turn on and off automatically"); sub: Tr.t("You can still switch by hand; it stays that way until the next time") }
    Repeater {
        model: st.on ? [{ k: "From", i: st.icons[0], t: Tr.t("Turn on") }, { k: "To", i: st.icons[1], t: Tr.t("Turn off") }] : []
        SetRow {
            id: tr
            required property var modelData
            readonly property int val: Prefs.o[st.name + modelData.k]
            function put(m) { Prefs.o[st.name + modelData.k] = (m + 1440) % 1440; }
            bar: st.bar; icon: modelData.i; title: modelData.t; sub: Tr.t("In steps of 15 minutes")
            PillButton { anchors.verticalCenter: parent.verticalCenter; bar: st.bar; text: "−"; onClicked: tr.put(tr.val - 15) }
            VolumeSlider {
                width: 220; anchors.verticalCenter: parent.verticalCenter
                value: Math.round(tr.val / 15); maxValue: 95; accentColor: st.bar.accentColor
                onMoved: p => tr.put(p * 15)
            }
            PillButton { anchors.verticalCenter: parent.verticalCenter; bar: st.bar; text: "+"; onClicked: tr.put(tr.val + 15) }
            Text {
                font.family: Theme.fontText; width: When.half ? 72 : 48; anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight; text: When.minutes(tr.val); color: Theme.c("#FFFFFF"); font.pixelSize: Theme.fsText
                font.weight: Font.DemiBold
            }
        }
    }
    Text {
        font.family: Theme.fontText; visible: st.on && Prefs.o[st.name + "From"] === Prefs.o[st.name + "To"]
        text: Tr.t("Both times are the same, so the schedule does nothing now."); color: Theme.c("#FFD166"); font.pixelSize: Theme.fsText
    }
}
