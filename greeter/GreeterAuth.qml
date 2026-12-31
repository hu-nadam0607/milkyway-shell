import QtQuick
import Quickshell
import Quickshell.Services.Greetd
import qs.core
import qs.lock

// Logs in through greetd. For trying it out in a window the password is only checked, the way the lock screen does it.
Scope {
    id: auth
    property bool trial: false
    property string user: ""
    property string password: ""      // kept only until greetd asks for it
    property string message: ""
    property bool busy: false
    readonly property bool available: trial || Greetd.available
    signal unlocked()
    signal failed()

    function submit(pw) {
        if (busy || pw === "") return;
        message = "";
        busy = true;
        if (trial) { check.submit(pw); return; }
        if (!Greetd.available) { fail(Tr.t("The login service doesn't answer")); return; }
        password = pw;
        Greetd.createSession(user);
    }
    function fail(m) { busy = false; password = ""; message = m; failed(); }
    function launch(session) {
        if (session) Greetd.launch(session.command, session.env);
    }

    Connections {
        target: auth.trial ? null : Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) { const pw = auth.password; auth.password = ""; Greetd.respond(pw); }
            else if (error) auth.message = message;
        }
        function onAuthFailure(message) { auth.fail(auth.message || Tr.t("Wrong password")); }
        function onError(error) { auth.fail(Tr.t("The login service doesn't answer")); }
        function onReadyToLaunch() { auth.busy = false; auth.unlocked(); }
    }
    LockAuth {
        id: check
        onUnlocked: { auth.busy = false; auth.unlocked(); }
        onFailed: auth.fail(check.message)
    }
}
