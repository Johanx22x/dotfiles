// What a slider means: where a value sits along it, and what a drag or a turn of the
// wheel asks for. It draws nothing and never changes `value` itself. It says where the
// user wants it, and whoever owns the value decides.

import QtQuick

QtObject {
    id: root

    property real value: 0
    property real maximum: 1

    // One notch of the wheel.
    property real step: 0.05
    property bool wheelEnabled: true

    // Where `value` is, 0 to 1. A value past the maximum is drawn at the end: PipeWire
    // can hold a volume above what a slider offers.
    readonly property real fraction: root.maximum > 0
        ? Math.max(0, Math.min(1, root.value / root.maximum))
        : 0

    signal moved(real value)

    // `fraction` is how far along the pointer is, and may be outside 0 to 1: a drag
    // goes on past the ends of the rail.
    function moveTo(fraction: real): void {
        root.moved(Math.max(0, Math.min(1, fraction)) * root.maximum);
    }

    // True when it was used. Pass that to the event's `accepted`, so that a slider
    // which ignores the wheel lets the list behind it scroll.
    function wheel(deltaY: real): bool {
        if (!root.wheelEnabled)
            return false;

        root.moved(Math.max(0, Math.min(root.maximum,
            root.value + (deltaY > 0 ? root.step : -root.step))));
        return true;
    }
}
