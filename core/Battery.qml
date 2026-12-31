pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// The battery of a laptop, as UPower measures it; several of them count as one. Nothing is polled.
// Also for the lock and login screens, so it knows nothing about the power modes. Without a battery "there" stays false and nobody shows anything.
Singleton {
    id: root
    readonly property var dev: UPower.displayDevice
    readonly property bool there: dev !== null && dev.ready && dev.isLaptopBattery && dev.isPresent
    readonly property int pct: there ? Math.round(dev.percentage * 100) : 0
    readonly property bool plugged: !UPower.onBattery
    readonly property bool charging: there && dev.state === UPowerDeviceState.Charging
    readonly property bool low: there && !plugged && pct <= 20
    readonly property string icon: charging ? "󰂄" : Theme.batteryIcon(pct)
    readonly property string status: {
        if (!there) return "";
        if (charging) return Tr.t("Charging") + (dev.timeToFull > 60 ? "  •  " + Tr.f("full in %1", root.time(dev.timeToFull)) : "");
        if (dev.state === UPowerDeviceState.FullyCharged || (plugged && pct >= 99)) return Tr.t("Fully charged");
        if (plugged) return Tr.t("Plugged in, not charging");
        return Tr.t("On battery") + (dev.timeToEmpty > 60 ? "  •  " + Tr.f("%1 left", root.time(dev.timeToEmpty)) : "");
    }
    function time(s) {
        const m = Math.round(s / 60);
        return m < 60 ? Tr.f("%1 min", m) : Tr.f("%1 h %2 min", Math.floor(m / 60), m % 60);
    }
}
