// The corners of one monitor, as the probe has them: square, so there is nothing to draw.

import QtQuick

Item {
    // The ShellScreen these corners belong to, from Variants in shell.qml.
    required property var modelData

    // THE LINE tests/shell-load.sh WATCHES FOR, and the only reason this
    // fixture prints anything at all. A theme swap rebuilds the surfaces
    // inside a running engine: nothing is written, nothing exits, and
    // "Configuration Loaded" is not printed a second time -- so from outside
    // the process there is no evidence it happened. Seven of these are.
    Component.onCompleted: console.log("theme-probe drew ScreenCorners.qml")
}
