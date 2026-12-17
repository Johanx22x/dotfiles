import QtQuick

// What every widget is: the size it was asked for and a margin.
Item {
    id: root

    property string size: "S"
    property bool bare: false
    property int margin: 14
    default property alias content: inside.data

    Item {
        id: inside

        anchors.fill: parent
        anchors.margins: root.margin
    }
}
