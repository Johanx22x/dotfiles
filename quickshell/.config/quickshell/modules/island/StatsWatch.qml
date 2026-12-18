import QtQuick

// One reader of SystemStats. While `when` is true it is counted in, and it
// counts itself out when `when` goes false or it is destroyed. Put one in
// whatever shows the numbers, with `when` bound to whether it is on screen.
QtObject {
    id: root

    property bool when: true
    property bool counted: false

    function sync(): void {
        if (root.when && !root.counted) {
            root.counted = true;
            SystemStats.watch();
        } else if (!root.when && root.counted) {
            root.counted = false;
            SystemStats.unwatch();
        }
    }

    onWhenChanged: root.sync()
    Component.onCompleted: root.sync()
    Component.onDestruction: {
        if (root.counted)
            SystemStats.unwatch();
    }
}
