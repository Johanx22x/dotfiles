// The piece that rounds an inside corner: a square with a quarter circle taken out.

import QtQuick
import QtQuick.Effects

Item {
    id: root

    property string corner: "topLeft"
    property int radius: 16
    property color fillColor: "black"

    implicitWidth: root.radius
    implicitHeight: root.radius

    // EXPLICIT RETURNS, AND THEY ARE NOT A TIDY-UP. This was a switch whose
    // cases were bare numbers -- `0; break;` -- and the angle arrived through
    // ECMAScript's completion value: the last expression a statement list
    // evaluated is what the binding returned. It worked, and nothing reading it
    // could tell that from a list of statements with no effect, which is also
    // what qmllint said of it. Measured equivalent before the change: both
    // forms give 180, 90 and 270 for bottomRight, topRight and an unknown
    // corner, and both re-evaluate when `corner` changes.
    rotation: {
        switch (root.corner) {
        case "topLeft":
            return 0;
        case "topRight":
            return 90;
        case "bottomRight":
            return 180;
        default:
            return 270;
        }
    }

    // What we keep: the whole square.
    Rectangle {
        id: square

        anchors.fill: parent
        color: root.fillColor

        // Rendered into a texture for the effect below, never drawn directly.
        visible: false
        layer.enabled: true
    }

    // What we remove: a circle centred on the INNER corner of the square, so
    // the quarter of it that overlaps is the bite taken out of the shape.
    Item {
        id: hole

        anchors.fill: parent

        visible: false
        layer.enabled: true

        Rectangle {
            x: 0
            y: 0
            width: root.radius * 2
            height: root.radius * 2
            radius: width / 2

            // This is the antialiasing the whole component exists for.
            antialiasing: true

            // Only the alpha matters: the mask is read as coverage.
            color: "black"
        }
    }

    MultiEffect {
        anchors.fill: parent

        source: square
        maskEnabled: true
        maskSource: hole
        // Keep the source where the mask is EMPTY, i.e. everywhere the circle
        // is not.
        maskInverted: true

        // WITHOUT THESE THE MASK IS A HARD THRESHOLD.
        // MultiEffect defaults to cutting the mask at a single value with no
        // spread, which throws away the very thing the circle was drawn for:
        // its antialiased edge. Measured, the thresholded version had ZERO
        // intermediate pixels along the curve -- worse than the Shape it
        // replaced. A threshold at the midpoint with full spread passes the
        // circle's own coverage through instead of rounding it to on/off.
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
}
