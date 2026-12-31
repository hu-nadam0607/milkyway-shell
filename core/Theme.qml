pragma Singleton
import QtQuick
import "palette.js" as Palette

QtObject {
    id: theme
    // --- Game mode: nothing moves, nothing shines through. The settings themselves stay as they are ---
    property bool lean: false
    function ms(t) { return lean ? 0 : t; }          // the length of every animation

    // How long the pointer has to stay before something opens: not felt, yet passing across opens nothing. Prefs.o.hoverWait comes on top.
    readonly property int hoverMs: 40

    // --- Light or dark ---
    // "auto" goes by the wallpaper: Prefs.o.wpLight says what its picture is like
    readonly property bool wantLight: Prefs.o.scheme === "light" || (Prefs.o.scheme !== "dark" && Prefs.o.wpLight)
    property bool light: false           // what texts and icons use; flips while the glass is halfway
    property real day: 0                 // the glass itself: 0 = night, 1 = day
    property bool settled: false
    onWantLightChanged: if (settled) { dayAnim.to = wantLight ? 1 : 0; dayAnim.restart(); flip.restart(); } else { light = wantLight; day = wantLight ? 1 : 0; }
    Component.onCompleted: { light = wantLight; day = wantLight ? 1 : 0; start.start(); }
    property Timer start: Timer { interval: 1500; onTriggered: theme.settled = true }
    property Timer flip: Timer { interval: 230; onTriggered: theme.light = theme.wantLight }
    property NumberAnimation dayAnim: NumberAnimation { target: theme; property: "day"; duration: theme.ms(460); easing.type: Easing.InOutSine }

    // Every colour in the code is written as it looks in the dark theme; this gives the one to paint with
    function c(hex) { return light ? Palette.light(hex) : hex; }
    // Accents come from wallpapers, so they may be too faint for text on the glass
    function readable(col) { return Palette.readable(col, light); }
    // A subdued accent: sinks into the glass in both themes
    function dim(col, k) { return light ? Palette.mix(col, glassColor, Math.min(0.75, (k - 1) * 0.5)) : Qt.darker(col, k); }
    readonly property color ink: light ? "#17305C" : "#FFFFFF"             // lines and stars drawn by shaders
    property bool overview: false                                          // Niri shows the workspaces as cards
    property real frameK: overview ? 0 : 1                                 // on those the shadow of the frame has no business
    Behavior on frameK { NumberAnimation { duration: theme.ms(220); easing.type: Easing.OutCubic } }
    readonly property real shadowK: 1 - 0.58 * day                         // a pale surface needs less shadow
    readonly property color veil: Qt.rgba((6 + 238 * day) / 255, (8 + 239 * day) / 255, (16 + 235 * day) / 255, 0.4)     // over the wallpaper of the lock screen

    // Palette
    readonly property color bgCard: c("#1A1E26")
    readonly property color bgInput: c("#22FFFFFF")

    // Bound to the wallpaper colour by the bar; on its own (lock screen) it stays at this default
    property color accent: "#7FC8FF"
    readonly property color accentBright: Qt.lighter(accent, 1.2)
    function accentA(a) { return Qt.rgba(accent.r, accent.g, accent.b, a); }

    readonly property color textPrimary: c("#E0E6ED")
    readonly property color textSecondary: c("#9AA5B1")
    readonly property color textMuted: c("#6E7B88")
    readonly property color borderActive: accentA(0.40)

    // Font
    readonly property string fontText: "Inter"
    readonly property string fontMono: "JetBrainsMono Nerd Font"      // icons, and the few places that need fixed width
    readonly property var tnum: ({ "tnum": 1 })                       // figures of equal width, for numbers that change

    // Sizes: all text uses fsText, rank comes from weight and colour instead
    readonly property int fsText: 13 + Prefs.o.fontStep
    readonly property int fsDisplay: 20 + Prefs.o.fontStep     // the few big numbers and names
    readonly property int fsIcon: 16 + Prefs.o.fontStep        // icon next to text
    readonly property int fsIconL: 18 + Prefs.o.fontStep       // icon on its own

    // Glass: every surface of the shell reads it from here (stored in style.json, changed in Settings)
    property real glassOpacity: 0.88
    property real glassBlur: 0.36
    property string glassWallpaper: ""   // only for surfaces without a WallpaperLayer, i.e. the lock screen
    onGlassWallpaperChanged: if (!wpManaged) wpSetFront(glassWallpaper)

    // State of the wallpaper transition. The wallpaper and all the glass draw from this, so they move as one
    property bool wpManaged: false
    property string wpSlot0: ""
    property string wpSlot1: ""
    property int wpFront: 0
    // Blurred picture of both slots (filled by GlassSlot), and the file each belongs to
    property string wpGlass0: ""
    property string wpGlass1: ""
    property string wpGlassFor0: ""
    property string wpGlassFor1: ""
    function wpSetGlass(i, url, path) {
        if (i === 0) { wpGlass0 = url; wpGlassFor0 = path; } else { wpGlass1 = url; wpGlassFor1 = path; }
    }
    readonly property bool wpBackReady: lean || (wpFront === 0 ? (wpSlot1 !== "" && wpGlassFor1 === wpSlot1) : (wpSlot0 !== "" && wpGlassFor0 === wpSlot0))
    property real wpProg: 0.0
    property real wpSeed: 0.0
    property point wpOrigin: Qt.point(1280, 540)
    property color wpAccent: accent
    property color wpAccent2: accent
    readonly property int wpDuration: ms(Prefs.o.wpMs)    // length of the wave in ms
    readonly property int wpColorMs: Math.round(wpDuration * 0.833)     // colour fade of the borders in ms, here and in Niri
    function wpSetFront(p) { if (wpFront === 0) wpSlot0 = p; else wpSlot1 = p; }
    function wpSetBack(p) { if (wpFront === 0) wpSlot1 = p; else wpSlot0 = p; }
    function wpFlip() { wpFront = 1 - wpFront; wpProg = 0.0; wpSetBack(""); }
    function fileUrl(p) { return !p ? "" : "file://" + p.replace("file://", "").split("/").map(encodeURIComponent).join("/"); }
    property bool glassEditing: false   // don't let style.json overwrite the slider while it's being dragged
    readonly property color glassColor: glass(glassNow)
    readonly property real glassNow: lean ? 1 : glassOpacity
    function glass(a) { a = 1 - (1 - a) * (1 - 0.3 * day);      // dark spots shining through disturb more on a pale surface
        return Qt.rgba((8 + 236 * day) / 255, (10 + 237 * day) / 255, (18 + 233 * day) / 255, a); }


    readonly property string batteryLow: "󰂃"      // also marks the messages about one
    // Battery icon and colour for 0-100
    function batteryIcon(p) { return String.fromCodePoint(p >= 95 ? 0xF0079 : (p < 5 ? 0xF008E : 0xF007A + Math.max(0, Math.min(8, Math.round(p / 10) - 1)))); }
    function batteryColor(p) { return p <= 20 ? c("#FF6B7A") : (p <= 40 ? c("#FFD166") : c("#7BE0A0")); }
    function wifiIcon(q) { return String.fromCodePoint(q >= 75 ? 0xF0928 : (q >= 50 ? 0xF0925 : (q >= 25 ? 0xF0922 : 0xF091F))); }
}
