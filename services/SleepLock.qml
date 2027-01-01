import Quickshell
import Quickshell.Io
import qs.core

// Locks before the computer sleeps, whoever sent it there: the power menu, the lid of a laptop or a command
Scope {
    Process {
        running: Prefs.ready && Prefs.o.sleepLock
        command: ["setpriv", "--pdeathsig", "TERM", Quickshell.shellPath("scripts/sleep_lock.sh")]
    }
}
