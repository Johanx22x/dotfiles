// The name of the page, in Title: the largest thing in the window by a long way.

import QtQuick
import qs
import qs.themes.windows

Text {
    height: Fluent.titleLine + Fluent.sectionHeaderBelow
    elide: Text.ElideRight
    font.family: Theme.fontFamily
    font.pointSize: Fluent.titleSize
    font.weight: Fluent.strongWeight
    color: Theme.textOnSurface
}
