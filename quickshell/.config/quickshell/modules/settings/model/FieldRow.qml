// A line of text to type.
//
// `text` is the draft and `stored` is what it was opened with. The theme's input
// hands every change to edit(), Enter or losing the focus to commit(), and Escape
// to cancel(); what is refused, and why, comes back in `error`.

import QtQuick

SettingsItem {
    id: root

    kind: "field"

    property string placeholder: ""
    property string stored: ""
    property string text: root.stored
    property string error: ""

    // The error is about the last attempt and not about what is written, so the
    // same text may be tried again.
    property bool retryable: false

    // What Enter and Escape do, where that is not obvious.
    property string hint: ""

    property bool secret: false

    // A filter rather than a value: it is used as it is typed, and drawn as a
    // search box.
    property bool live: false

    // It appeared because of a click, so it should have the keyboard already.
    property bool grabs: false

    signal edited(string text)
    signal committed(string text)
    signal cancelled

    onStoredChanged: {
        root.text = root.stored;
        root.sent = root.stored;
    }

    function edit(text: string): void {
        root.text = text;
        root.edited(text);
    }

    // What was last sent, so that leaving a field after Enter does not send it twice.
    property string sent: root.stored

    function commit(): void {
        if (root.error !== "" && !root.retryable)
            return;
        root.sent = root.text;
        root.committed(root.text);
    }

    // The focus went somewhere else: what was typed counts, except in a filter, which
    // has been answering all along, and in a password, which has to be meant.
    function leave(): void {
        if (!root.live && !root.secret && root.text !== root.sent)
            root.commit();
    }

    function cancel(): void {
        root.text = root.stored;
        root.edited(root.text);
        root.cancelled();
    }
}
