import QtQuick
import Quickshell

// Full-screen and region screenshots: saved, copied to the clipboard, then announced in the island
Scope {
    id: sc
    signal taken(string file, bool region, bool draw)
    signal failed()

    // draw: to be drawn on at once
    property bool draw: false
    function take(region, wait, draw) { if (region) sc.draw = Boolean(draw); (region ? regionShot : fullShot).start(wait); }

    // Two of them, so an unfinished selection never holds up a full screenshot
    Shot { id: fullShot; onTaken: file => { flash.trigger(); sc.taken(file, false, false); } onFailed: sc.failed() }
    Shot { id: regionShot; region: true; onTaken: file => { flash.trigger(); sc.taken(file, true, sc.draw); } onFailed: sc.failed() }
    ScreenshotFlash { id: flash }
}
