import QtQuick
import qs.core

// Shares out the room on the bar, so that on a narrow screen nothing runs into the island in the middle.
// What gives way, in this order: the title of the window, the name of the song (down to its note), the date, the percentages.
// What is decided here is how things stand at rest. While they move, the "now" values hold them to the room there is at that
// moment; whatever still doesn't fit pushes the island aside.
QtObject {
    id: fit
    required property var bar
    required property var left
    required property var pill
    required property var right
    readonly property real gap: 12
    readonly property real half: bar.width / 2
    readonly property real leftRoom: half - gap - left.end

    // --- The date and the percentages ---
    readonly property real songLeast: right.songWanted ? right.noteW + gap : 0
    readonly property real quietRoom: half - gap - right.restW - songLeast
    readonly property int date: {                       // 0: as set, 1: the short one, 2: none
        const most = Math.min(leftRoom, quietRoom - right.trayMore);
        for (let d = 0; d < 2; d++) if (pill.bareAt(d) / 2 <= most) return d;
        return 2;
    }
    // Seen with the tray closed: if they went as it opens, it would slip away from under the pointer
    readonly property bool tight: pill.bareAt(2) / 2 > quietRoom

    // --- The two texts ---
    readonly property var share: {
        const bare = pill.bareAt(date) / 2;
        const room = half - gap - (right.restW - (tight ? right.labelsW : 0) + right.trayMore) - songLeast - bare;
        const song = right.songWanted ? right.songW : 0, title = Math.min(pill.titleW, 2 * (leftRoom - bare));
        const titleLeast = Math.min(pill.titleW, 110), songShort = Math.min(song, 96);
        let t = title, s = song;
        if (t / 2 + s > room) t = Math.max(titleLeast, 2 * (room - s));
        if (t / 2 + s > room) s = Math.max(songShort, room - t / 2);
        if (t / 2 + s > room || t > title || t < titleLeast) { t = 0; s = Math.min(song, room); }
        if (s < songShort / 2) s = 0;
        return { title: Math.floor(Math.max(0, t)), song: Math.floor(Math.max(0, s)) };
    }
    readonly property real title: share.title
    readonly property real song: share.song

    // --- Right now ---
    readonly property real roomNow: half - gap - right.rowW - right.noteNow
    readonly property real songNow: Math.max(0, Math.min(right.songGrow, Math.floor(roomNow - pillAt(pill.titleGrow) / 2)))
    readonly property real titleNow: Math.max(0, Math.min(pill.titleGrow, Math.floor(2 * (roomNow - songNow) - pill.bareNow)))
    readonly property real shift: {
        const own = pillAt(titleNow) / 2, over = roomNow - songNow - own, spare = leftRoom - own;
        return over < 0 ? Math.max(over, Math.min(0, -spare)) : spare < 0 ? Math.min(-spare, over) : 0;
    }
    function pillAt(title) { return Math.max(108, pill.bareNow + title); }
}
