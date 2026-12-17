import QtQuick
import qs.components
import "../components"

// The menu of a tray icon, in the shape every other menu here has.
Item {
    id: root

    required property var handle
    property string side: "right"
    readonly property int radius: 12
    signal done

    implicitWidth: list.implicitWidth
    implicitHeight: list.implicitHeight

    MenuModel {
        id: menu

        handle: root.handle
        onDone: root.done()
    }

    MenuList {
        id: list

        entries: {
            const out = menu.nested ? [{ text: "Back", run: () => menu.back() }, {}] : [];
            for (const entry of menu.entries.values) {
                if (entry.isSeparator) {
                    if (out.length > 0 && out[out.length - 1].text)
                        out.push({});
                } else if (entry.enabled) {
                    const mark = entry.checkState !== Qt.Unchecked ? "✓ " : "";
                    out.push({ text: mark + entry.text + (entry.hasChildren ? "  ›" : ""), run: () => menu.activate(entry) });
                }
            }
            return out;
        }
    }
}
