pragma Singleton
import QtQuick
import Quickshell

// Starts programs with the environment meant for them instead of the shell's own (see autostart.kdl of the Niri config)
Singleton {
    function run(command, folder) {
        Quickshell.execDetached(["env", "-u", "MALLOC_CONF", "-C", folder || ".", "QT_QPA_PLATFORMTHEME=qtengine"].concat(Array.from(command)));
    }
}
