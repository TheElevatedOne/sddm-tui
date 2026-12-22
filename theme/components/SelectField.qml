// A one-line chooser:  ◀ Hyprland                 2/5 ▶
// Left/Right (or the wheel, or the arrows) step through the list, Space or a click opens it.
import QtQuick

Item {
    id: field

    required property Theme ui
    property string text: ""
    property int index: 0
    property int count: 0
    property bool showCounter: count > 1
    signal stepped(int delta)
    signal opened

    readonly property bool lit: activeFocus
    height: ui.ch

    Rectangle {
        anchors.fill: parent
        color: field.lit ? field.ui.selection : field.ui.field
    }

    Txt {
        ui: field.ui
        x: 0
        width: field.ui.cw
        horizontalAlignment: Text.AlignHCenter
        text: "◀"
        color: field.count > 1 ? (field.lit ? field.ui.accent : field.ui.muted) : field.ui.dim
    }
    Txt {
        id: value
        ui: field.ui
        x: 2 * field.ui.cw
        width: field.width - x - counter.width - 3 * field.ui.cw
        text: field.text
        elide: Text.ElideRight
        color: field.ui.text
        font: field.lit ? field.ui.fontBold : field.ui.font
    }
    Txt {
        id: counter
        ui: field.ui
        visible: field.showCounter
        x: field.width - width - 2 * field.ui.cw
        width: field.showCounter ? text.length * field.ui.cw : 0
        text: (field.index + 1) + "/" + field.count
        color: field.lit ? field.ui.muted : field.ui.dim
    }
    Txt {
        ui: field.ui
        x: field.width - field.ui.cw
        width: field.ui.cw
        horizontalAlignment: Text.AlignHCenter
        text: "▶"
        color: field.count > 1 ? (field.lit ? field.ui.accent : field.ui.muted) : field.ui.dim
    }

    MouseArea {
        anchors.fill: parent
        onClicked: mouse => {
            field.forceActiveFocus()
            if (mouse.x < 2 * field.ui.cw)
                field.stepped(-1)
            else if (mouse.x >= field.width - 2 * field.ui.cw)
                field.stepped(1)
            else
                field.opened()
        }
        onWheel: wheel => field.stepped(wheel.angleDelta.y > 0 ? -1 : 1)
    }

    Keys.onLeftPressed: stepped(-1)
    Keys.onRightPressed: stepped(1)
    Keys.onSpacePressed: opened()
}
