import QtQuick
import Quickshell
import qs.components
import qs.core
import qs.frame
import qs.wallpaper

// Everything a screen other than the main one gets: wallpaper, frame and a plain bar. The panels stay on the main screen.
Scope {
    id: xs
    required property var modelData      // the screen
    required property var main           // TopBar
    required property var niriState      // NiriState
    required property var wallpaper      // WallpaperLayer

    ExtraBar { id: extra; screen: xs.modelData; main: xs.main; niri: xs.niriState; pics: glass }
    GlassPics { id: glass; k: extra.scrW / Math.max(1, xs.main.scrW) }
    WallpaperWindow { screen: xs.modelData; visible: !xs.wallpaper.hidden; bar: extra; pics: glass }
    LazyLoader { active: xs.wallpaper.videoLive && Prefs.o.shadow > 0; VideoShadow { bar: extra } }
}
