import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.core

// Tells when sound starts going to, or coming from, another device
Scope {
    id: aw
    signal switched(string kind, string name, string icon)

    readonly property string out: aw.nameOf(Pipewire.defaultAudioSink)
    readonly property string mic: aw.nameOf(Pipewire.defaultAudioSource)
    function nameOf(n) { return n ? (n.description || n.nickname || n.name || "") : ""; }
    function iconOf(name) {
        const t = name.toLowerCase();
        return /head(phone|set)|earbud|buds|airpods|fejhallgat|fülhallgat|bluez/.test(t) ? "󰋋" : (/hdmi|displayport|monitor|tv\b/.test(t) ? "󰍹" : "󰓃");
    }

    // Devices come and go in several steps; only where it settles counts
    property var told: null             // null until the state at startup is known
    onOutChanged: quiet.restart()
    onMicChanged: quiet.restart()
    Timer { interval: 4000; running: true; onTriggered: aw.told = { out: aw.out, mic: aw.mic } }
    Timer {
        id: quiet
        interval: 450
        onTriggered: {
            if (aw.told === null) return;
            const old = aw.told;
            aw.told = { out: aw.out || old.out, mic: aw.mic || old.mic };
            if (aw.out !== "" && aw.out !== old.out) aw.switched("out", aw.out, aw.iconOf(aw.out + " " + Pipewire.defaultAudioSink.name));
            if (aw.mic !== "" && aw.mic !== old.mic) aw.switched("mic", aw.mic, "󰍬");
        }
    }
}
