// A key to be chosen by pressing it.
//
// The theme gives it the keyboard while `capturing` and hands every press to
// press(). The answer is an xkb keysym name, which is what both compositors bind.

import QtQuick

SettingsItem {
    id: root

    kind: "key"

    property string keyName: ""

    property bool capturing: false
    property bool refused: false

    readonly property string prompt: root.refused ? "Not that key"
        : root.capturing ? "Press a key" : root.keyName

    signal picked(string keysym)

    function start(): void {
        root.refused = false;
        root.capturing = true;
    }

    function cancel(): void {
        root.capturing = false;
        root.refused = false;
    }

    function press(key: int, repeated: bool): void {
        if (!root.capturing || repeated)
            return;
        if (key === Qt.Key_Escape) {
            root.cancel();
            return;
        }
        const keysym = root.keysymFor(key);
        if (keysym === "") {
            root.refused = true;
            refusal.restart();
            return;
        }
        root.cancel();
        root.picked(keysym);
    }

    readonly property Timer refusal: Timer {
        interval: 1400
        onTriggered: root.refused = false
    }

    // Empty for a modifier, and for anything with no name worth binding.
    function keysymFor(key: int): string {
        if (key >= Qt.Key_A && key <= Qt.Key_Z)
            return String.fromCharCode(97 + (key - Qt.Key_A));
        if (key >= Qt.Key_0 && key <= Qt.Key_9)
            return String.fromCharCode(48 + (key - Qt.Key_0));
        // Contiguous in Qt, and F13 upwards is the interesting half here:
        // a keyboard that can send one has a key nothing else wants.
        if (key >= Qt.Key_F1 && key <= Qt.Key_F35)
            return `F${key - Qt.Key_F1 + 1}`;

        switch (key) {
        case Qt.Key_Space:        return "space";
        case Qt.Key_Backslash:    return "backslash";
        case Qt.Key_Bar:          return "bar";
        case Qt.Key_Slash:        return "slash";
        case Qt.Key_Question:     return "question";
        case Qt.Key_Semicolon:    return "semicolon";
        case Qt.Key_Colon:        return "colon";
        case Qt.Key_Apostrophe:   return "apostrophe";
        case Qt.Key_QuoteDbl:     return "quotedbl";
        case Qt.Key_BracketLeft:  return "bracketleft";
        case Qt.Key_BracketRight: return "bracketright";
        case Qt.Key_BraceLeft:    return "braceleft";
        case Qt.Key_BraceRight:   return "braceright";
        case Qt.Key_Comma:        return "comma";
        case Qt.Key_Period:       return "period";
        case Qt.Key_Minus:        return "minus";
        case Qt.Key_Underscore:   return "underscore";
        case Qt.Key_Equal:        return "equal";
        case Qt.Key_Plus:         return "plus";
        case Qt.Key_QuoteLeft:    return "grave";
        case Qt.Key_AsciiTilde:   return "asciitilde";
        case Qt.Key_Less:         return "less";
        case Qt.Key_Greater:      return "greater";
        case Qt.Key_Exclam:       return "exclam";
        case Qt.Key_At:           return "at";
        case Qt.Key_NumberSign:   return "numbersign";
        case Qt.Key_Dollar:       return "dollar";
        case Qt.Key_Percent:      return "percent";
        case Qt.Key_AsciiCircum:  return "asciicircum";
        case Qt.Key_Ampersand:    return "ampersand";
        case Qt.Key_Asterisk:     return "asterisk";
        case Qt.Key_ParenLeft:    return "parenleft";
        case Qt.Key_ParenRight:   return "parenright";
        case Qt.Key_Tab:          return "Tab";
        case Qt.Key_Return:       return "Return";
        case Qt.Key_Enter:        return "Return";
        case Qt.Key_Backspace:    return "BackSpace";
        case Qt.Key_Insert:       return "Insert";
        case Qt.Key_Delete:       return "Delete";
        case Qt.Key_Home:         return "Home";
        case Qt.Key_End:          return "End";
        case Qt.Key_PageUp:       return "Page_Up";
        case Qt.Key_PageDown:     return "Page_Down";
        case Qt.Key_Up:           return "Up";
        case Qt.Key_Down:         return "Down";
        case Qt.Key_Left:         return "Left";
        case Qt.Key_Right:        return "Right";
        case Qt.Key_Menu:         return "Menu";
        case Qt.Key_Print:        return "Print";
        case Qt.Key_Pause:        return "Pause";
        default:                  return "";
        }
    }
}
