// A box drawn on the character grid, like an ncurses window:
//
//   ┌─ title ──────────── right ─┐
//   │                            │
//   ├────────────────────────────┤   <- separators: [row]
//   │                            │
//   └─ footer ─────────── right ─┘
//
// The border runs through the middle of the outer cells, the way box-drawing characters
// do in a terminal, so text placed with cell() lines up with it exactly. Children are
// positioned in cells relative to the frame's top-left corner (column 0 / row 0 is the border).
import QtQuick

Item {
    id: frame

    required property Theme ui
    property int cols: 40
    property int rows: 10
    property string title: ""
    property string titleRight: ""
    property string footer: ""
    property string footerRight: ""
    property var separators: []
    property bool active: false
    property color fill: ui.base
    property color borderColor: active ? ui.borderFocus : ui.border
    property color titleColor: active ? ui.accent : ui.muted
    property bool shadow: ui.shadows
    // No box, no fill, no titles: only the grid the children sit on.
    property bool plain: false

    width: cols * ui.cw
    height: rows * ui.ch

    readonly property int lineX: Math.floor(ui.cw / 2 - ui.bw / 2)
    readonly property int lineY: Math.floor(ui.ch / 2 - ui.bw / 2)

    // dialog(1)-style drop shadow: two columns right, one row down.
    Rectangle {
        visible: frame.shadow && !frame.plain
        x: box.x + 2 * frame.ui.cw
        y: box.y + frame.ui.ch
        width: box.width
        height: box.height
        color: frame.ui.shadow
        z: -1
    }

    // Fill and border share one rectangle whose edge is the line, so nothing leaks outside it.
    Rectangle {
        id: box
        x: frame.lineX
        y: frame.lineY
        width: frame.width - 2 * frame.lineX
        height: frame.height - 2 * frame.lineY
        visible: !frame.plain
        color: frame.fill
        border.width: frame.ui.bw
        border.color: frame.borderColor
    }

    Repeater {
        model: frame.plain ? [] : frame.separators
        Rectangle {
            required property int modelData
            x: frame.lineX
            y: modelData * frame.ui.ch + frame.lineY
            width: frame.width - 2 * frame.lineX
            height: frame.ui.bw
            color: frame.borderColor
        }
    }

    // A title set into the border: the line is cut where the text sits, nothing more.
    component Label: Item {
        property alias text: label.text
        property alias textColor: label.color
        visible: label.text.length > 0 && !frame.plain
        width: (label.text.length + 2) * frame.ui.cw
        height: frame.ui.ch
        // The dialog style cuts only the line. A float in a terminal owns the whole cell, so in the nvim
        // style the cell is filled and nothing behind the title shows through.
        Rectangle {
            y: frame.ui.nvim ? 0 : frame.lineY - 1
            width: parent.width
            height: frame.ui.nvim ? frame.ui.ch : frame.ui.bw + 2
            color: frame.fill
        }
        Rectangle {
            visible: frame.ui.nvim
            y: frame.lineY
            width: frame.ui.cw / 2
            height: frame.ui.bw
            color: frame.borderColor
        }
        Rectangle {
            visible: frame.ui.nvim
            x: parent.width - width
            y: frame.lineY
            width: frame.ui.cw / 2
            height: frame.ui.bw
            color: frame.borderColor
        }
        Text {
            id: label
            x: frame.ui.cw
            width: text.length * frame.ui.cw
            height: frame.ui.ch
            verticalAlignment: Text.AlignVCenter
            font: frame.ui.fontBold
            renderType: frame.ui.renderType
            textFormat: Text.PlainText
            color: frame.titleColor
        }
    }

    Label { x: 2 * frame.ui.cw; text: frame.title }
    Label { x: frame.width - width - 2 * frame.ui.cw; text: frame.titleRight }
    Label {
        x: 2 * frame.ui.cw
        y: frame.height - frame.ui.ch
        text: frame.footer
        textColor: frame.ui.muted
    }
    Label {
        x: frame.width - width - 2 * frame.ui.cw
        y: frame.height - frame.ui.ch
        text: frame.footerRight
        textColor: frame.ui.muted
    }
}
