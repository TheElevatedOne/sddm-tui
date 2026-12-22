// tmux-style status line. left/right are lists of { text, fg, bg, bold } segments.
import QtQuick

Rectangle {
    id: bar

    required property Theme ui
    property var leftSegments: []
    property var rightSegments: []
    property string centerText: ""

    height: ui.ch
    color: ui.base

    component Segment: Rectangle {
        id: seg
        required property var modelData
        width: (modelData.text.length + 2) * bar.ui.cw
        height: bar.ui.ch
        color: modelData.bg !== undefined ? modelData.bg : bar.ui.base
        Txt {
            ui: bar.ui
            x: bar.ui.cw
            text: seg.modelData.text
            color: seg.modelData.fg !== undefined ? seg.modelData.fg : bar.ui.text
            font: seg.modelData.bold ? bar.ui.fontBold : bar.ui.font
        }
    }

    Row {
        id: leftRow
        Repeater { model: bar.leftSegments; Segment {} }
    }

    Txt {
        ui: bar.ui
        x: leftRow.width + bar.ui.cw
        width: Math.max(0, rightRow.x - x - bar.ui.cw)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: bar.centerText
        color: bar.ui.muted
    }

    Row {
        id: rightRow
        x: bar.width - width
        Repeater { model: bar.rightSegments; Segment {} }
    }
}
