// A pop-up list in a box, like a dialog --menu. Items are { text, hint } objects.
// Up/Down/Home/End/PgUp/PgDn move, typing a letter jumps to the next item starting with it,
// Enter picks, Esc closes. The mouse works too.
import QtQuick

FocusScope {
    id: menu

    required property Theme ui
    property string title: ""
    property var items: []
    property int currentIndex: 0
    property int maxRows: 10
    property int minCols: 20
    signal picked(int index)
    signal canceled

    readonly property int visibleRows: Math.max(1, Math.min(items.length, maxRows))
    readonly property int hintCols: {
        let n = 0
        for (const it of items)
            n = Math.max(n, (it.hint || "").length)
        return n
    }
    readonly property int textCols: {
        let n = title.length + 4
        for (const it of items)
            n = Math.max(n, (it.text || "").length)
        return n
    }
    property int cols: Math.max(minCols, textCols + (hintCols ? hintCols + 3 : 0) + 6)

    width: frame.width
    height: frame.height

    function move(d) {
        if (!items.length)
            return
        currentIndex = Math.max(0, Math.min(items.length - 1, currentIndex + d))
    }

    Frame {
        id: frame
        ui: menu.ui
        cols: menu.cols
        rows: menu.visibleRows + 2
        title: menu.title
        active: menu.activeFocus
        footerRight: menu.items.length > menu.maxRows ? (menu.currentIndex + 1) + "/" + menu.items.length : ""

        ListView {
            id: list
            x: 2 * menu.ui.cw
            y: menu.ui.ch
            width: (menu.cols - 4) * menu.ui.cw
            height: menu.visibleRows * menu.ui.ch
            clip: true
            model: menu.items
            currentIndex: menu.currentIndex
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            highlightFollowsCurrentItem: true
            interactive: false
            keyNavigationEnabled: false

            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool current: index === menu.currentIndex
                width: list.width
                height: menu.ui.ch

                Rectangle {
                    anchors.fill: parent
                    color: row.current ? menu.ui.accent : "transparent"
                }
                Txt {
                    ui: menu.ui
                    x: menu.ui.cw
                    width: parent.width - x - hint.width - 2 * menu.ui.cw
                    elide: Text.ElideRight
                    text: row.modelData.text
                    font: row.current ? menu.ui.fontBold : menu.ui.font
                    color: row.current ? menu.ui.accentText : menu.ui.text
                }
                Txt {
                    id: hint
                    ui: menu.ui
                    x: parent.width - width - menu.ui.cw
                    width: (row.modelData.hint || "").length * menu.ui.cw
                    text: row.modelData.hint || ""
                    color: row.current ? menu.ui.accentText : menu.ui.muted
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: menu.currentIndex = row.index
                    onClicked: menu.picked(row.index)
                }
            }

            WheelHandler {
                onWheel: event => menu.move(event.angleDelta.y > 0 ? -1 : 1)
            }
        }
    }

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Up: case Qt.Key_Backtab:
            move(-1); break
        case Qt.Key_Down: case Qt.Key_Tab:
            move(1); break
        case Qt.Key_Home: currentIndex = 0; break
        case Qt.Key_End: currentIndex = items.length - 1; break
        case Qt.Key_PageUp: move(-visibleRows); break
        case Qt.Key_PageDown: move(visibleRows); break
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space:
            if (items.length)
                picked(currentIndex)
            break
        case Qt.Key_Escape: case Qt.Key_Left:
            canceled(); break
        default: {
            const t = (event.text || "").toLowerCase()
            if (t.length !== 1 || t < " ") {
                event.accepted = false
                return
            }
            for (let i = 1; i <= items.length; ++i) {
                const j = (currentIndex + i) % items.length
                if ((items[j].text || "").toLowerCase().startsWith(t)) {
                    currentIndex = j
                    break
                }
            }
        }
        }
        event.accepted = true
    }
}
