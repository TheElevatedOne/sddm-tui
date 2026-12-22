// A text entry bar with a terminal block cursor. Used for the password and for typing a
// user name. echo: "mask" draws one maskChar per character, "none" shows nothing at all
// (like sudo), "normal" shows the text.
import QtQuick

// A FocusScope, so the field reports activeFocus while its TextInput has it.
FocusScope {
    id: field

    required property Theme ui
    property string echo: "normal"
    property string maskChar: "*"
    property string placeholder: ""
    // Short note at the right end of the bar, e.g. CAPS.
    property string badge: ""
    property color badgeColor: ui.warning
    readonly property alias text: textInput.text
    readonly property alias input: textInput
    signal accepted

    function clear() { textInput.clear() }

    readonly property bool lit: textInput.activeFocus
    height: ui.ch
    activeFocusOnTab: false

    Rectangle {
        anchors.fill: parent
        color: field.lit ? field.ui.selection : field.ui.field
    }

    // Block cursor, drawn under the glyphs so the character beneath it stays readable.
    // Not a cursorDelegate: TextInput hides that whenever the window isn't active.
    Rectangle {
        id: cursor
        x: textInput.x + Math.round(textInput.cursorRectangle.x)
        width: field.ui.cw
        height: field.ui.ch
        color: field.ui.accent
        visible: textInput.activeFocus && blink.on && x + width <= textInput.x + textInput.width + field.ui.cw

        Timer {
            id: blink
            property bool on: true
            interval: 530
            repeat: true
            running: textInput.activeFocus && field.ui.cursorBlink
            onRunningChanged: on = true
            onTriggered: on = !on
        }
        Connections {
            target: textInput
            function onCursorPositionChanged() { blink.on = true; if (blink.running) blink.restart() }
            function onTextChanged() { blink.on = true; if (blink.running) blink.restart() }
        }
    }

    TextInput {
        id: textInput
        focus: true
        x: field.ui.cw
        width: field.width - x - (badgeText.visible ? badgeText.width + 2 * field.ui.cw : field.ui.cw)
        height: field.ui.ch
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        font: field.lit ? field.ui.fontBold : field.ui.font
        renderType: field.ui.renderType
        color: field.ui.text
        selectionColor: field.ui.accent
        selectedTextColor: field.ui.accentText
        selectByMouse: true
        echoMode: field.echo === "none" ? TextInput.NoEcho
                : field.echo === "mask" ? TextInput.Password : TextInput.Normal
        passwordCharacter: field.maskChar.length ? field.maskChar[0] : "*"
        passwordMaskDelay: 0
        inputMethodHints: field.echo === "normal" ? Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                                                  : Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhHiddenText

        // TextInput's own cursor is replaced by the block below.
        cursorDelegate: Item {}

        Keys.onReturnPressed: field.accepted()
        Keys.onEnterPressed: field.accepted()
        Keys.onPressed: event => {
            // readline: Ctrl+U clears the line, Ctrl+W deletes the previous word
            if (event.modifiers & Qt.ControlModifier) {
                if (event.key === Qt.Key_U) {
                    textInput.remove(0, textInput.cursorPosition)
                    event.accepted = true
                } else if (event.key === Qt.Key_W || event.key === Qt.Key_Backspace) {
                    if (field.echo !== "normal") {
                        textInput.remove(0, textInput.cursorPosition)
                    } else {
                        const before = textInput.text.slice(0, textInput.cursorPosition)
                        const cut = before.replace(/\S+\s*$/, "").length
                        textInput.remove(cut, textInput.cursorPosition)
                    }
                    event.accepted = true
                }
            }
        }
    }

    Txt {
        ui: field.ui
        x: textInput.x
        visible: textInput.text.length === 0 && field.placeholder.length > 0
        text: field.placeholder
        color: field.lit ? field.ui.muted : field.ui.dim
        font: field.ui.font
    }

    Txt {
        id: badgeText
        ui: field.ui
        visible: field.badge.length > 0
        x: field.width - width - field.ui.cw
        width: field.badge.length * field.ui.cw
        text: field.badge
        color: field.badgeColor
        font: field.ui.fontBold
    }
}
