import QtQuick
import qs.core

// An icon of the bar, its middle exactly on the middle of what it sits in. Ordinary text snaps to whole pixels, which at this
// size leaves icons visibly high or low; drawn as curves it may sit between two. The icons are drawn around 0.36 em above the baseline.
Text {
    id: g
    property real turn: 0            // in degrees, around the middle of the icon itself
    font.family: Theme.fontMono
    font.pixelSize: Theme.fsIconL
    renderType: Text.CurveRendering
    anchors.verticalCenter: parent.verticalCenter
    anchors.alignWhenCentered: false
    anchors.verticalCenterOffset: 0.36 * font.pixelSize + height / 2 - baselineOffset
    transform: Rotation { origin.x: g.width / 2; origin.y: g.baselineOffset - 0.36 * g.font.pixelSize; angle: g.turn }
}
