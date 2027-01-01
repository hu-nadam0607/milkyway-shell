pragma Singleton
import QtQuick

// How the three kinds look and what they are called, for the dots on the bar and for the line in the open island
QtObject {
    readonly property var colours: ({ mic: "#FF9F43", cam: "#3DDC84", screen: "#4DA3FF" })
    readonly property var icons: ({ mic: "󰍬", cam: "󰄀", screen: "󰍹" })
    // What to say about one of them: "Microphone: Discord"
    function line(use) { return name(use.kind) + (use.names.length ? ": " + use.names.join(", ") : ""); }
    function name(kind) { return kind === "mic" ? Tr.t("Microphone") : kind === "cam" ? Tr.t("Camera") : Tr.t("Screen"); }
}
