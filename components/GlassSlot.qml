import QtQuick
import QtQuick.Effects
import qs.core

// Bakes the blurred version of one wallpaper. Runs once and hands the finished picture to Theme,
// where every glass surface picks it up; all the working layers are released afterwards.
Item {
    id: slot
    property int index: 0
    property var pics: Theme             // where the finished pictures go
    property real screenW: 2560
    property real screenH: 1080
    readonly property string path: Theme.lean ? "" : (index === 0 ? Theme.wpSlot0 : Theme.wpSlot1)      // game mode needs no glass
    readonly property real blur: Theme.glassBlur
    // Half resolution is plenty once it's blurred; without blur we need all of it
    readonly property real res: blur > 0 ? 0.5 : 1.0
    property var result: null
    property bool dirty: false
    property bool busy: false

    onPathChanged: refresh()
    onBlurChanged: refresh()
    onScreenWChanged: refresh()
    onScreenHChanged: refresh()
    Component.onCompleted: refresh()
    function refresh() {
        if (path === "") {
            dirty = false;
            slot.pics.wpSetGlass(index, "", "");
            result = null;
            work.active = false;
        } else {
            dirty = true;
            frames.n = 0;
            idle.stop();
            work.active = true;
        }
    }

    Loader {
        id: work
        active: false
        opacity: 0.0
        enabled: false
        sourceComponent: Item {
            width: Math.round(slot.screenW * slot.res)
            height: Math.round(slot.screenH * slot.res)
            readonly property bool ready: img.status === Image.Ready
            readonly property alias output: fx
            Item {
                id: full
                anchors.fill: parent
                opacity: 0.0
                layer.enabled: true
                Image {
                    id: img
                    anchors.fill: parent
                    source: Theme.fileUrl(slot.path)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            MultiEffect {
                id: fx
                anchors.fill: parent
                source: full
                blurEnabled: slot.blur > 0
                blur: slot.blur
                blurMax: 32
                brightness: -0.32
                saturation: -0.35
                autoPaddingEnabled: false
            }
        }
    }
    // The blur takes a few frames to work through all its passes
    FrameAnimation {
        id: frames
        property int n: 0
        running: slot.dirty && !slot.busy && !pause.running
        onTriggered: if (work.item && work.item.ready && ++n >= 3) slot.bake()
    }
    function bake() {
        const p = path;
        dirty = false;
        busy = true;
        const ok = work.item.output.grabToImage(r => {
            busy = false;
            if (p !== slot.path) return;
            slot.pics.wpSetGlass(slot.index, r.url, p);
            slot.result = r;
            if (!slot.dirty) idle.restart();
        }, Qt.size(work.item.width, work.item.height));
        if (!ok) { busy = false; dirty = true; frames.n = 0; pause.restart(); }      // no screen at the moment
    }
    Timer { id: pause; interval: 1000 }
    Timer { id: idle; interval: 600; onTriggered: if (!slot.dirty && !slot.busy) work.active = false }
}
