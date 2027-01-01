import QtQuick
import qs.core
import qs.services

Column {
    id: pg
    required property var win
    readonly property var bar: win.bar
    readonly property var times: v => (v / 100).toFixed(1).replace(".", Tr.comma) + "×"
    readonly property var signed: v => (v > 0 ? "+" : "") + v
    visible: setup.ready
    spacing: 9

    InputSetup { id: setup; onFailed: pg.win.sys.say(Tr.t("Could not be saved")) }

    SetHead { bar: pg.bar; text: Tr.t("Mouse") }
    SetSlider { bar: pg.bar; store: setup; key: "speed"; min: -100; max: 100; step: 5; fmt: pg.signed; icon: "󰍽"; title: Tr.t("Pointer speed"); sub: Tr.t("0 is the default") }
    SetSwitch { bar: pg.bar; store: setup; key: "flat"; invert: true; icon: "󰓅"; title: Tr.t("Acceleration"); sub: Tr.t("Quick movements take the pointer further; many turn this off for games") }
    SetSlider { bar: pg.bar; store: setup; key: "scroll"; min: 25; max: 400; step: 25; fmt: pg.times; icon: "󰹹"; title: Tr.t("Scrolling speed") }
    SetSwitch { bar: pg.bar; store: setup; key: "natural"; icon: "󰹹"; title: Tr.t("Natural scrolling"); sub: Tr.t("The content moves with the wheel, like on a phone") }
    SetSwitch { bar: pg.bar; store: setup; key: "left"; icon: "󰩂"; title: Tr.t("Left-handed mouse"); sub: Tr.t("Swaps the two buttons") }

    SetHead { visible: pg.pad; bar: pg.bar; text: "Touchpad" }
    readonly property bool pad: Boolean(setup.o.touchpad)
    SetSlider { visible: pg.pad; bar: pg.bar; store: setup; key: "padSpeed"; min: -100; max: 100; step: 5; fmt: pg.signed; icon: "󰍽"; title: Tr.t("Pointer speed"); sub: Tr.t("0 is the default") }
    SetSlider { visible: pg.pad; bar: pg.bar; store: setup; key: "padScroll"; min: 25; max: 400; step: 25; fmt: pg.times; icon: "󰹹"; title: Tr.t("Scrolling speed") }
    SetSwitch { visible: pg.pad; bar: pg.bar; store: setup; key: "tap"; icon: "󰩂"; title: Tr.t("Tap to click") }
    SetSwitch { visible: pg.pad; bar: pg.bar; store: setup; key: "padNatural"; icon: "󰹹"; title: Tr.t("Natural scrolling"); sub: Tr.t("The content moves with your fingers, like on a phone") }
    SetSwitch { visible: pg.pad; bar: pg.bar; store: setup; key: "padTyping"; icon: "󰌌"; title: Tr.t("Pause while typing"); sub: Tr.t("Your palm won't move the pointer") }
    SetSwitch { visible: pg.pad; bar: pg.bar; store: setup; key: "padOff"; icon: "󰍾"; title: Tr.t("Off while a mouse is connected") }

    SetHead { bar: pg.bar; text: Tr.t("Mouse and windows") }
    SetSwitch { bar: pg.bar; store: setup; key: "follow"; icon: "󰖲"; title: Tr.t("The window under the pointer is active"); sub: Tr.t("Switches without a click") }
    SetSwitch { bar: pg.bar; store: setup; key: "warp"; icon: "󰓾"; title: Tr.t("The pointer jumps to the active window"); sub: Tr.t("When switching with the keyboard") }
}
