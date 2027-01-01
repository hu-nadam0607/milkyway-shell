pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The user's settings (~/.config/milkyway-shell/prefs.json). Read and write Prefs.o.<key>; saving happens by itself.
// The defaults are repeated per page in "def", which is what the reset button works from.
Singleton {
    id: root
    readonly property alias o: a
    readonly property var def: ({
        screen: { mainScreen: "" },
        night: { nightK: 4500, nightAuto: false, nightFrom: 1260, nightTo: 420 },
        idle: { idleOn: false, idleDim: 5, idleLock: 10, idleOff: 15, idleSleep: 0, idleMedia: true, idleFull: true, sleepLock: true },
        style: { scheme: "auto", fontStep: 0, ownIcons: true, ownCursor: true },
        wall: { wpPair: false, wpEvery: 0, wpFolder: "" },
        launcher: { learn: true },
        glass: { shadow: 100 },
        motion: { tempo: 100, bounce: 100, spinPace: 1, wsPulse: true, wpLive: true, wpMs: 1500 },
        bar: { barWs: true, barMedia: true, barBt: true, barWifi: true, barVolume: true, barBright: true, barBattery: true, trayCollapse: true, capLeft: true, capMedia: true, capTray: true, capSystem: true, capFill: true, capSunk: true },
        island: { barTitle: true, viz: true, islandHover: true, islandTab: -1, osd: true, osdMs: 1600, hintKeys: true, hintAudio: true, hintModes: true, privacy: true },
        notif: { dnd: false, dndAuto: false, dndFrom: 1320, dndTo: 420, notifSecs: 5, notifSound: true, notifLoud: 60, notifGroup: true, lockContent: true },
        edges: { edgeLauncher: true, edgePower: true, edgeNotifs: true, edgeQuick: true, edgeWallpaper: true, notifTab: true, quickTab: true, wpTab: true, hoverWait: 0,
                 quickBt: true, quickWifi: true, quickGame: true, quickLive: true, quickShot: true, quickRec: true, quickPower: true },
        power: { battLow: true, saverAt: 0, saverCalm: false },
        record: { recSound: true, recMic: false },
        clip: { clipOn: true, clipMax: 100 },
        updates: { updOn: true, updHours: 3, updSkip: "" },
        date: { hour12: false, dateOrder: "auto", dateNames: true, dateDay: true, clockDate: false, clockLong: true },
        general: { welcome: true, city: "Budapest", lat: 47.4979, lon: 19.0402 }
    })
    // Scales every spring: 1 at 100% tempo
    readonly property real timeK: 100 / Math.max(25, a.tempo)

    // While the file is being read the values arrive one by one, with defaults among them. Nothing may be decided from them before this.
    property bool ready: false

    readonly property bool capAny: a.capFill || a.capSunk

    function changed(page) {
        const d = root.def[page];
        return d !== undefined && Object.keys(d).some(k => a[k] !== d[k]);
    }
    function reset(page) { const d = root.def[page]; for (const k in d) a[k] = d[k]; }

    FileView {
        id: file
        path: Paths.prefs
        blockLoading: true
        printErrors: false
        onAdapterUpdated: save.restart()
        onLoaded: root.ready = true
        onLoadFailed: root.ready = true         // there is none yet: the defaults it is
        JsonAdapter {
            id: a
            property string lang: "en"          // "en" or "hu"
            property string scheme: "auto"      // "auto", "light" or "dark"
            property bool wpLight: false        // is the wallpaper mostly light? (measured by wallpapers.py)
            property string mainScreen: ""      // name of the screen with the panels; empty: the first
            property int shadow: 100
            property int fontStep: 0
            property bool ownIcons: true        // programs as planets, folders with an orbit
            property bool ownCursor: true
            property bool capLeft: true
            property bool capMedia: true
            property bool capTray: true
            property bool capSystem: true
            property bool capFill: true         // capsules have a coloured edge and a ground of their own
            property bool capSunk: true         // capsules are sunk into the glass; goes with or without the above
            property bool notifTab: true
            property bool quickTab: true
            property bool wpTab: true
            property bool quickBt: true         // which of the quick switches are there
            property bool quickWifi: true
            property bool quickGame: true
            property bool quickLive: true
            property bool quickShot: true
            property bool quickRec: true
            property bool quickPower: true      // the power modes above them
            property bool battLow: true         // warn at 20, 10 and 5 percent
            property int saverAt: 0             // percent from which the power saver comes by itself, 0: never
            property string saverWas: ""        // the mode before that, until the charger comes
            property bool saverCalm: false      // fewer pictures a second in the power saver
            property bool barWs: true
            property bool barTitle: true
            property bool barMedia: true
            property bool barBt: true
            property bool barWifi: true
            property bool barVolume: true
            property bool barBright: true       // only there if the screen can be told
            property bool barBattery: true      // only there if the computer has one
            property bool trayCollapse: true
            property bool viz: true
            property bool islandHover: true
            property int islandTab: -1          // -1: last used, 9: Media while playing, 0-3: always that tab
            property bool edgeLauncher: true
            property bool edgePower: true
            property bool edgeNotifs: true
            property bool edgeQuick: true
            property bool edgeWallpaper: true
            property int hoverWait: 0
            property int tempo: 100
            property int bounce: 100
            property int spinPace: 1
            property bool wsPulse: true
            property bool wpPair: false         // a wallpaper of its own for each theme: wpDay and wpNight
            property string wpDay: ""
            property string wpNight: ""
            property int wpEvery: 0             // minutes until another one comes, 0: never
            property string wpFolder: ""        // from this folder in Pictures/Wallpapers only
            property int wpSince: 0             // when it last changed, in seconds since 1970
            property bool learn: true           // the launcher puts first what is used often
            property string pins: ""            // and these above it, one id of a program per line
            property bool wpLive: true          // a live wallpaper moves
            property int wpMs: 1500
            property bool dnd: false
            property bool dndAuto: false
            property int dndFrom: 1320          // minutes since midnight
            property int dndTo: 420
            property int dndUntil: 0            // muted until then, in minutes since 1970; 0: no such end
            property string dndMark: ""         // the last scheduled switch that was carried out
            property int notifSecs: 5
            property bool notifSound: true
            property int notifLoud: 60
            property bool notifGroup: true      // those of one program lie on top of each other
            property bool osd: true
            property int osdMs: 1600
            property bool hintKeys: true        // Caps Lock and Num Lock in the island
            property bool hintAudio: true       // a change of speaker or microphone
            property bool hintModes: true       // Night Shift and Do not disturb
            property bool privacy: true         // dots for who uses the microphone, the camera or the screen
            property int timerOwn: 15           // minutes offered beside the fixed ones
            property int timerLen: 0            // the timer: seconds in all,
            property real timerEnd: 0           // when it ends, in seconds since 1970; 0: not running,
            property int timerLeft: 0           // and what is left of it while it is paused
            property bool lockContent: true
            property bool night: false
            property int nightK: 4500           // in kelvin
            property bool nightAuto: false
            property int nightFrom: 1260        // minutes since midnight
            property int nightTo: 420
            property string nightMark: ""       // the last scheduled switch that was carried out
            property bool idleOn: false         // nothing happens by itself until the user wants it
            property int idleDim: 5             // minutes, 0: never
            property int idleLock: 10
            property int idleOff: 15
            property int idleSleep: 0           // only on battery
            property bool idleMedia: true
            property bool idleFull: true
            property bool sleepLock: true       // lock before the computer goes to sleep
            property bool recSound: true        // recordings of the screen have what is playing
            property bool recMic: false         // and what is said
            property bool clipOn: true          // remember what was copied
            property int clipMax: 100
            property string emojiLast: ""       // the ones picked lately, the newest first
            property bool updOn: true           // look for updates of the installed programs
            property int updHours: 3
            property string updSkip: ""         // package managers left out, by their id in updates.py
            property bool welcome: true         // greet at every login
            property bool hour12: false
            property string dateOrder: "auto"   // "ymd", "dmy", "mdy", or by the language
            property bool dateNames: true       // months by name
            property bool dateDay: true         // with the day of the week
            property bool clockDate: false      // next to the clock on the bar
            property bool clockLong: true       // written out in full there
            property string city: "Budapest"
            property real lat: 47.4979
            property real lon: 19.0402
        }
    }
    Timer { id: save; interval: 400; onTriggered: file.writeAdapter() }
}
