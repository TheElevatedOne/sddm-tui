// One line of text on the character grid.
import QtQuick

Text {
    required property Theme ui
    height: ui.ch
    verticalAlignment: Text.AlignVCenter
    font: ui.font
    color: ui.text
    renderType: ui.renderType
    textFormat: Text.PlainText
}
