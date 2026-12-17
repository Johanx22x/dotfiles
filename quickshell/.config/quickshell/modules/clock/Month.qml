// One month laid out in weeks, for a calendar to draw.

import QtQuick

QtObject {
    id: root

    // 0 is Sunday, as in JavaScript and Qt. The locale's by default.
    property int firstDayOfWeek: Qt.locale().firstDayOfWeek % 7

    // Months away from the current one. Put it back to 0 to return to today.
    property int offset: 0

    readonly property date first:
        new Date(Time.now.getFullYear(), Time.now.getMonth() + root.offset, 1)

    readonly property string title: Qt.formatDate(root.first, "MMMM yyyy")

    // The days of the week as JavaScript numbers, in the order they are shown.
    readonly property var weekdays: [0, 1, 2, 3, 4, 5, 6].map(i => (root.firstDayOfWeek + i) % 7)

    // Six weeks, always: a month never needs more, and a grid that changes height
    // while somebody steps through it moves the arrow out from under the pointer.
    //
    // [{ day, inMonth, today }]
    readonly property var days: {
        const lead = (root.first.getDay() - root.firstDayOfWeek + 7) % 7;
        const today = Time.now.toDateString();
        const out = [];
        for (let i = 0; i < 42; i++) {
            const date = new Date(root.first.getFullYear(), root.first.getMonth(), 1 - lead + i);
            out.push({
                day: date.getDate(),
                inMonth: date.getMonth() === root.first.getMonth(),
                today: date.toDateString() === today
            });
        }
        return out;
    }
}
