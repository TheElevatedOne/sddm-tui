// The status line of lualine.nvim: sections a b c on the left, x y z on the right, divided by the powerline
// triangles. They are painted here instead of taken from the font, so they fill the row on any font.
//   segments: lists of { text, fg, bg, bold }
import QtQuick

Rectangle {
    id: bar

    required property Theme ui
    property var leftSegments: []
    property var rightSegments: []

    height: ui.ch
    color: ui.base

    component Arrow: Canvas {
        property color from: "transparent"   // the section the triangle belongs to
        property color to: bar.ui.base       // what it points into
        property bool pointsLeft: false      // for the right-hand sections
        width: Math.max(2, Math.round(bar.ui.ch * 0.5))
        height: bar.ui.ch
        onFromChanged: requestPaint()
        onToChanged: requestPaint()
        onPaint: {
            const c = getContext("2d")
            c.reset()
            c.fillStyle = to
            c.fillRect(0, 0, width, height)
            c.fillStyle = from
            c.beginPath()
            if (pointsLeft) {
                c.moveTo(width, 0); c.lineTo(0, height / 2); c.lineTo(width, height)
            } else {
                c.moveTo(0, 0); c.lineTo(width, height / 2); c.lineTo(0, height)
            }
            c.closePath()
            c.fill()
        }
    }

    component Segment: Rectangle {
        id: seg
        property var data_: ({})
        width: (String(data_.text).length + 2) * bar.ui.cw
        height: bar.ui.ch
        color: data_.bg !== undefined ? data_.bg : bar.ui.base
        Txt {
            ui: bar.ui
            x: bar.ui.cw
            text: seg.data_.text
            color: seg.data_.fg !== undefined ? seg.data_.fg : bar.ui.text
            font: seg.data_.bold ? bar.ui.fontBold : bar.ui.font
        }
    }

    Row {
        Repeater {
            model: bar.leftSegments
            Row {
                id: l
                required property var modelData
                required property int index
                Segment { data_: l.modelData }
                Arrow {
                    from: l.modelData.bg !== undefined ? l.modelData.bg : bar.ui.base
                    to: l.index + 1 < bar.leftSegments.length && bar.leftSegments[l.index + 1].bg !== undefined
                        ? bar.leftSegments[l.index + 1].bg : bar.ui.base
                }
            }
        }
    }

    Row {
        x: bar.width - width
        Repeater {
            model: bar.rightSegments
            Row {
                id: r
                required property var modelData
                required property int index
                Arrow {
                    pointsLeft: true
                    from: r.modelData.bg !== undefined ? r.modelData.bg : bar.ui.base
                    to: r.index > 0 && bar.rightSegments[r.index - 1].bg !== undefined
                        ? bar.rightSegments[r.index - 1].bg : bar.ui.base
                }
                Segment { data_: r.modelData }
            }
        }
    }
}
