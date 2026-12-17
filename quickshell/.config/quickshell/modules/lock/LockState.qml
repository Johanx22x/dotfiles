pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import QtQuick
import qs.modules

// The lock: whether it is on, what has been typed, and who says it may open.
//
// THE THEME NEVER SEES THE PASSWORD. It gets how many characters there are and
// draws that many dots. The text lives here, goes to PAM once and is dropped.
//
// Only a key or the menu locks. Nothing here watches for an idle desktop, and
// that is on purpose: see docs/adr/0005.
Singleton {
    id: root

    readonly property bool locked: kept.locked
    readonly property int length: secret.text.length
    readonly property bool checking: pam.active
    property bool capsLock: false

    // What went wrong last, in the words PAM used when it used any. Arch turns
    // an account away for ten minutes after three failures (pam_faillock), and
    // PAM is the only one that knows it happened.
    property string problem: ""
    // Counts up on every refusal, so a theme can shake on the second one too.
    property int refusals: 0

    QtObject {
        id: secret

        property string text: ""
    }

    // A reload of the shell is not a way in.
    PersistentProperties {
        id: kept

        reloadableId: "session-lock"
        property bool locked: false
    }

    // AND NEITHER IS A SHELL THAT DIED. The compositor keeps the screen locked
    // when its locker goes away, so what is missing then is somewhere to type.
    // This file says a lock was on; a shell that starts and finds it locks again
    // and brings the prompt back. It is in the runtime directory, which the
    // system empties at logout.
    readonly property string markerPath: `${Quickshell.env("XDG_RUNTIME_DIR")}/desktop-shell-locked`

    FileView {
        id: marker

        path: root.markerPath
        blockLoading: true
        blockWrites: true
        printErrors: false
    }

    Component.onCompleted: if (marker.text().trim() === "locked")
        kept.locked = true

    function lock(): void {
        if (root.locked)
            return;
        Surfaces.closeAll();
        root.forget();
        root.problem = "";
        marker.setText("locked\n");
        kept.locked = true;
    }

    function unlock(): void {
        root.forget();
        root.problem = "";
        marker.setText("open\n");
        kept.locked = false;
    }

    function forget(): void {
        secret.text = "";
    }

    // ---------------- Typing ------------------------------------------------

    // Every key of the locked session comes through here. Qt has no Caps Lock
    // modifier, so it is read off a letter that disagrees with Shift.
    function key(event: var): void {
        event.accepted = true;
        if (root.checking)
            return;
        switch (event.key) {
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.submit();
            return;
        case Qt.Key_Escape:
            root.forget();
            root.problem = "";
            return;
        case Qt.Key_Backspace:
            secret.text = event.modifiers & Qt.ControlModifier ? "" : secret.text.slice(0, -1);
            return;
        case Qt.Key_CapsLock:
            root.capsLock = !root.capsLock;
            return;
        }
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;
        const text = event.text;
        if (text === "" || text.charCodeAt(0) < 32 || text.charCodeAt(0) === 127)
            return;
        if (text.toLowerCase() !== text.toUpperCase())
            root.capsLock = (text === text.toUpperCase()) !== ((event.modifiers & Qt.ShiftModifier) !== 0);
        root.problem = "";
        secret.text += text;
    }

    function submit(): void {
        if (!root.locked || root.checking || root.length === 0)
            return;
        root.problem = "";
        if (!pam.start())
            root.refuse("The password could not be checked");
    }

    function refuse(why: string): void {
        root.forget();
        root.problem = why;
        root.refusals += 1;
    }

    PamContext {
        id: pam

        // The stack `login` uses, which every Arch machine has. Nothing is
        // installed into /etc/pam.d for this.
        config: "login"

        property string said: ""

        onActiveChanged: if (pam.active)
            pam.said = ""
        onPamMessage: {
            if (pam.responseRequired) {
                pam.respond(secret.text);
                root.forget();
            } else if (pam.message !== "") {
                pam.said = pam.message;
            }
        }
        onCompleted: result => {
            if (result === PamResult.Success)
                root.unlock();
            else
                root.refuse(pam.said !== "" ? pam.said : "Wrong password");
        }
        onError: root.refuse("The password could not be checked")
    }

    IpcHandler {
        target: "lock"

        // There is no unlock here, and there must not be: anything running in
        // the session could call it.
        function lock(): void {
            Actions.run("lock");
        }

        function status(): string {
            return root.locked ? "locked" : "open";
        }
    }
}
