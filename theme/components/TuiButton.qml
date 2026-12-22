// A button. In the dialog style it is dialog(1)'s < Login >, reverse video when focused. In the nvim style it
// is a row of the dashboard: icon and label on the left, its key on the right, the cursor line when focused.
import QtQuick

Item {
    id: button

    required property Theme ui
    property string text: ""
    // Index of the hotkey letter in text, drawn in the warning colour (-1 for none).
    property int hotkey: -1
    // nvim style only: Nerd Font icon, the key shown on the right, the width of the row and where the label starts.
    property string icon: ""
    property string keyHint: ""
    property int rowWidth: 0
    property int labelX: 0
    signal clicked

    readonly property bool row: ui.nvim && rowWidth > 0
    readonly property bool lit: activeFocus || mouse.pressed
    width: row ? rowWidth : (text.length + 4) * ui.cw
    height: ui.ch

    Rectangle {
        anchors.fill: parent
        color: !button.lit ? "transparent" : button.row ? button.ui.selection : button.ui.accent
    }

    // ── dialog style ──────────────────────────────────────────────────────
    Txt {
        ui: button.ui
        visible: !button.row
        x: 0
        text: "<"
        color: button.lit ? button.ui.accentText : button.ui.muted
    }
    Txt {
        ui: button.ui
        visible: !button.row
        x: 2 * button.ui.cw
        textFormat: Text.StyledText
        font: button.ui.fontBold
        color: button.lit ? button.ui.accentText : button.ui.text
        text: {
            const t = button.text
            const k = button.hotkey
            const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;")
            if (k < 0 || k >= t.length)
                return esc(t)
            const hk = button.lit ? button.ui.accentText : button.ui.warning
            return esc(t.slice(0, k)) + "<font color=\"" + hk + "\">" + esc(t[k]) + "</font>" + esc(t.slice(k + 1))
        }
    }
    Txt {
        ui: button.ui
        visible: !button.row
        x: button.width - button.ui.cw
        text: ">"
        color: button.lit ? button.ui.accentText : button.ui.muted
    }

    // ── nvim style ────────────────────────────────────────────────────────
    Txt {
        ui: button.ui
        visible: button.row && button.ui.icons && button.icon.length > 0
        x: button.labelX
        text: button.icon
        color: button.ui.accent
    }
    Txt {
        ui: button.ui
        visible: button.row
        x: button.labelX + (button.ui.icons && button.icon.length > 0 ? 3 * button.ui.cw : 0)
        text: button.text
        font: button.lit ? button.ui.fontBold : button.ui.font
        color: button.ui.text
    }
    Txt {
        ui: button.ui
        visible: button.row
        x: button.width - width - 2 * button.ui.cw
        text: button.keyHint
        color: button.ui.warning
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        onClicked: {
            button.forceActiveFocus()
            button.clicked()
        }
    }

    Keys.onSpacePressed: clicked()
}
