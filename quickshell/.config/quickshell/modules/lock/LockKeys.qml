import QtQuick

// Takes the keyboard of a locked monitor. It sits under the theme's drawing and
// belongs to the core, so a lock screen that fails to load is an ugly lock
// screen and not a locked-out desktop: the password can still be typed blind.
Item {
    id: root

    focus: true
    Keys.onPressed: event => LockState.key(event)
    Component.onCompleted: root.forceActiveFocus()
    onActiveFocusChanged: if (!root.activeFocus)
        Qt.callLater(root.forceActiveFocus)
}
