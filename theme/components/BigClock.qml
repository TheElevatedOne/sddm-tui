// The time in the digits of blockfont.h (https://github.com/TheElevatedOne/blockfont.h): a 3×5
// bitmap per digit, each pixel a square as tall as a line, digits half a square apart.
// Characters other than digits and ':' (AM/PM, spaces) are printed as normal text.
import QtQuick

Item {
    id: clock

    required property Theme ui
    property date now: new Date()
    property string format: "hh:mm"
    property color color: ui.accent

    readonly property var glyphs: ({
        "0": ["111", "101", "101", "101", "111"],
        "1": ["010", "110", "010", "010", "111"],
        "2": ["111", "001", "111", "100", "111"],
        "3": ["111", "001", "011", "001", "111"],
        "4": ["101", "101", "111", "001", "001"],
        "5": ["111", "100", "111", "001", "111"],
        "6": ["111", "100", "111", "101", "111"],
        "7": ["111", "001", "001", "001", "001"],
        "8": ["111", "101", "111", "101", "111"],
        "9": ["111", "101", "111", "001", "111"],
        ":": ["000", "010", "000", "010", "000"]
    })

    readonly property string shown: Qt.locale().toString(now, format)
    // Split into big glyphs and trailing plain text (e.g. "PM").
    readonly property var parts: {
        const out = []
        let rest = ""
        for (const c of shown) {
            if (glyphs[c] !== undefined && rest === "")
                out.push(c)
            else
                rest += c
        }
        return { big: out, rest: rest.trim() }
    }

    readonly property int px: ui.ch   // one bitmap pixel, square
    readonly property int gap: Math.round(px / 2)

    width: row.width + (suffix.visible ? suffix.width + ui.cw : 0)
    height: 5 * px

    Row {
        id: row
        spacing: clock.gap
        Repeater {
            model: clock.parts.big
            Item {
                id: glyph
                required property string modelData
                readonly property var bits: clock.glyphs[modelData]
                width: bits[0].length * clock.px
                height: 5 * clock.px
                Repeater {
                    model: 5 * glyph.bits[0].length
                    Rectangle {
                        required property int index
                        readonly property int r: Math.floor(index / glyph.bits[0].length)
                        readonly property int c: index % glyph.bits[0].length
                        visible: glyph.bits[r][c] === "1"
                        x: c * clock.px
                        y: r * clock.px
                        width: clock.px
                        height: clock.px
                        color: clock.color
                    }
                }
            }
        }
    }

    Txt {
        id: suffix
        ui: clock.ui
        visible: clock.parts.rest.length > 0
        anchors.left: row.right
        anchors.leftMargin: clock.ui.cw
        anchors.bottom: row.bottom
        text: clock.parts.rest
        font: clock.ui.fontBold
        color: clock.color
    }
}
