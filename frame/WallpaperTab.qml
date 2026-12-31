import QtQuick
import qs.core

// Leads to the wallpapers, on the left edge just above the bottom corner
EdgeTab {
    id: wt
    shaped: Prefs.o.wpTab
    onLeft: true
    taken: bar.wallpapersShown
    clickable: !Prefs.o.edgeWallpaper
    onClicked: bar.toggleWallpapersRequested()
    WallpaperIcon { anchors.centerIn: parent; bar: wt.bar; lit: wt.lit; small: !wt.shaped }
}
