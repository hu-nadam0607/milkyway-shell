import QtQuick
import Quickshell
import Quickshell.Services.Pam
import qs.core

// Checks the password through PAM, for the current user.
Scope {
    id: auth

    property string password: ""   // kept only for as long as the check takes
    property string message: ""
    property bool busy: false
    signal unlocked()
    signal failed()

    function submit(pw) {
        if (busy || pw === "") return;
        password = pw;
        message = "";
        busy = true;
        if (!pam.start()) fail(Tr.t("A jelszó-ellenőrzés nem indult el"));
    }

    function fail(m) {
        busy = false;
        password = "";
        message = m;
        failed();
    }

    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (responseRequired) respond(auth.password);
            else if (messageIsError && message !== "") auth.message = message;
        }
        onCompleted: function(result) {
            if (result === PamResult.Success) {
                auth.busy = false;
                auth.password = "";
                auth.unlocked();
            } else if (result === PamResult.MaxTries) auth.fail(Tr.t("Túl sok próbálkozás, várj egy kicsit"));
            else auth.fail(auth.message !== "" ? auth.message : Tr.t("Hibás jelszó"));
        }
    }
}
