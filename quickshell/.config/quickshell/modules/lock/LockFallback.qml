import QtQuick

// THE ONE THING THE CORE DRAWS, and tests/theme-seam.py names it as the exception.
// A theme that fails to load anywhere else leaves something missing. Here it would
// leave a black screen that takes a password without saying so.
Text {
    text: LockState.problem || "Locked. Type your password and press Enter."
    color: "white"
    font.pixelSize: 18
}
