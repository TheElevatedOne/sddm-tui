// The login screen on the primary monitor: clock, login window, status line and pop-ups.
import QtQuick
import QtQml

FocusScope {
    id: screen

    required property Theme ui
    // SDDM context objects, passed in from Main.qml.
    property var sddm: null
    property var userModel: null
    property var sessionModel: null
    property var keyboard: null

    focus: true

    // ── settings ──────────────────────────────────────────────────────────
    readonly property string clockStyle: ui.str("ClockStyle", "big")          // big | small | none
    readonly property string clockFormat: ui.str("ClockFormat", "hh:mm")
    readonly property string dateFormat: ui.str("DateFormat", "dddd, d MMMM yyyy")
    readonly property string statusTimeFormat: ui.str("StatusTimeFormat", "hh:mm")
    readonly property string statusDateFormat: ui.str("StatusDateFormat", "ddd d MMM")
    readonly property string statusPosition: ui.str("StatusBar", "bottom")      // bottom | top | none
    readonly property string userDisplay: ui.str("UserDisplay", "name")         // name | realname | both
    readonly property string passwordEcho: ui.str("PasswordEcho", "mask")       // mask | none | normal
    readonly property string passwordChar: ui.str("PasswordChar", "*")
    readonly property bool forceUserInput: ui.str("UserInput", "select") === "text"
    readonly property string hostName: sddm && sddm.hostName ? sddm.hostName : "localhost"
    readonly property string windowTitle: ui.str("Title", "login").replace(/%h/g, hostName)
    readonly property int windowCols: Math.max(44, ui.num("Width", 56))
    readonly property real verticalPosition: Math.max(0, Math.min(1, ui.num("VerticalPosition", 0.5)))

    // ── state ─────────────────────────────────────────────────────────────
    property int userIndex: 0
    property int sessionIndex: 0
    property bool manualUser: forceUserInput
    property bool busy: false
    property string message: ""
    property string messageKind: "info"   // info | error | warn | busy | ok
    property bool flash: false
    property date now: new Date()
    property string menuKind: ""          // "" | users | sessions | power | help
    property Item focusBeforeMenu: null

    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: screen.now = new Date()
    }

    // Model rows as plain objects, so they can be read from JavaScript.
    Instantiator {
        id: users
        model: screen.userModel
        delegate: QtObject {
            required property string name
            required property string realName
            required property bool needsPassword
        }
    }
    Instantiator {
        id: sessions
        model: screen.sessionModel
        delegate: QtObject {
            required property string name
            required property string comment
        }
    }

    readonly property var user: users.count > 0 && userIndex >= 0 && userIndex < users.count ? users.objectAt(userIndex) : null
    readonly property var session: sessions.count > 0 && sessionIndex >= 0 && sessionIndex < sessions.count ? sessions.objectAt(sessionIndex) : null
    readonly property bool needsPassword: manualUser || !user || user.needsPassword !== false

    function userLabel(u) {
        if (!u)
            return ""
        const real = (u.realName || "").trim()
        if (userDisplay === "realname" && real)
            return real
        if (userDisplay === "both" && real && real !== u.name)
            return u.name + " (" + real + ")"
        return u.name
    }

    readonly property var powerActions: {
        const s = sddm
        const out = []
        if (!s)
            return out
        if (s.canPowerOff) out.push({ text: qsTr("Shut down"), hint: "", run: () => s.powerOff() })
        if (s.canReboot) out.push({ text: qsTr("Reboot"), hint: "", run: () => s.reboot() })
        if (s.canSuspend) out.push({ text: qsTr("Suspend"), hint: "", run: () => s.suspend() })
        if (s.canHibernate) out.push({ text: qsTr("Hibernate"), hint: "", run: () => s.hibernate() })
        if (s.canHybridSleep) out.push({ text: qsTr("Hybrid sleep"), hint: "", run: () => s.hybridSleep() })
        return out
    }

    readonly property bool capsLock: keyboard ? !!keyboard.capsLock : false
    readonly property bool numLock: keyboard ? !!keyboard.numLock : false
    readonly property var layouts: keyboard && keyboard.layouts ? keyboard.layouts : []
    readonly property string layoutName: {
        if (!keyboard || !layouts.length)
            return ""
        const l = layouts[keyboard.currentLayout]
        return l ? (l.shortName || l.longName || "") : ""
    }

    // ── actions ───────────────────────────────────────────────────────────
    // What a status line would call the state the screen is in.
    readonly property string modeName: busy ? "LOGIN" : menuKind ? "SELECT"
                                     : (password.activeFocus || userInput.activeFocus) ? "INSERT" : "NORMAL"
    readonly property color modeColor: busy ? ui.muted : menuKind ? ui.warning
                                     : modeName === "INSERT" ? ui.success : ui.accent
    function rowLabel(icon, text) {
        if (!ui.nvim)
            return text
        return (ui.icons ? icon + "  " : "") + text.charAt(0).toUpperCase() + text.slice(1)
    }

    function say(text, kind) {
        message = text
        messageKind = kind || "info"
    }

    function focusOrder() {
        const out = [userInput.visible ? userInput : userSelect]
        if (needsPassword)
            out.push(password)
        out.push(sessionSelect, loginButton)
        if (powerActions.length)
            out.push(powerButton)
        return out
    }
    function focusStep(d) {
        const order = focusOrder()
        let i = order.findIndex(it => it.activeFocus)
        i = i < 0 ? 0 : (i + d + order.length) % order.length
        order[i].forceActiveFocus()
    }
    function focusStart() {
        if (manualUser && userInput.text.length === 0)
            userInput.forceActiveFocus()
        else if (needsPassword)
            password.forceActiveFocus()
        else
            loginButton.forceActiveFocus()
    }

    function stepUser(d) {
        if (manualUser || users.count < 2)
            return
        userIndex = (userIndex + d + users.count) % users.count
    }
    function stepSession(d) {
        if (sessions.count < 2)
            return
        sessionIndex = (sessionIndex + d + sessions.count) % sessions.count
    }
    function cycleLayout() {
        if (keyboard && layouts.length > 1)
            keyboard.currentLayout = (keyboard.currentLayout + 1) % layouts.length
    }

    function login() {
        if (busy || !sddm)
            return
        const name = manualUser ? userInput.text.trim() : (user ? user.name : "")
        if (!name) {
            say(qsTr("enter a user name"), "warn")
            userInput.forceActiveFocus()
            return
        }
        busy = true
        say(qsTr("authenticating %1").arg(name), "busy")
        sddm.login(name, needsPassword ? password.text : "", sessionIndex)
    }

    function openMenu(kind) {
        if (busy)
            return
        if (kind === "users" && users.count === 0)
            kind = ""
        if (kind === "sessions" && sessions.count === 0)
            kind = ""
        if (kind === "power" && powerActions.length === 0)
            kind = ""
        if (!kind)
            return
        if (!menuKind)
            focusBeforeMenu = focusOrder().find(it => it.activeFocus) || null
        menuKind = kind
        if (kind === "help") {
            help.forceActiveFocus()
            return
        }
        menu.currentIndex = kind === "users" ? (manualUser ? users.count : userIndex)
                          : kind === "sessions" ? sessionIndex : 0
        menu.forceActiveFocus()
    }
    function closeMenu() {
        menuKind = ""
        if (focusBeforeMenu)
            focusBeforeMenu.forceActiveFocus()
        else
            focusStart()
    }
    function pick(i) {
        const kind = menuKind
        closeMenu()
        if (kind === "users") {
            if (i >= users.count) {
                manualUser = true
                userInput.forceActiveFocus()
            } else {
                manualUser = forceUserInput
                userIndex = i
                focusStart()
            }
        } else if (kind === "sessions") {
            sessionIndex = i
        } else if (kind === "power") {
            say(qsTr("%1…").arg(powerActions[i].text.toLowerCase()), "busy")
            powerActions[i].run()
        }
    }

    Connections {
        target: screen.sddm
        ignoreUnknownSignals: true
        function onLoginFailed() {
            screen.busy = false
            password.clear()
            screen.say(qsTr("login incorrect"), "error")
            flasher.count = 0
            flasher.restart()
            screen.focusStart()
        }
        function onLoginSucceeded() {
            screen.say(qsTr("starting %1").arg(screen.session ? screen.session.name : qsTr("session")), "ok")
        }
        function onInformationMessage(message) {
            screen.say(message, "info")
        }
    }

    Timer {
        id: flasher
        property int count: 0
        interval: 110
        repeat: true
        onTriggered: {
            screen.flash = !screen.flash
            if (++count >= 6) {
                stop()
                screen.flash = false
            }
        }
    }

    Component.onCompleted: {
        if (userModel && userModel.lastIndex >= 0 && userModel.lastIndex < users.count)
            userIndex = userModel.lastIndex
        if (users.count === 0)
            manualUser = true
        if (manualUser && userModel && userModel.lastUser)
            userInput.input.text = userModel.lastUser
        if (sessionModel && sessionModel.lastIndex >= 0 && sessionModel.lastIndex < sessions.count)
            sessionIndex = sessionModel.lastIndex
        Qt.callLater(focusStart)
    }

    // Typing anywhere goes to the password (or the user name), like a terminal prompt.
    Keys.onPressed: event => {
        if (menuKind === "help") {
            closeMenu()
            event.accepted = true
            return
        }
        switch (event.key) {
        case Qt.Key_F1: openMenu("help"); break
        case Qt.Key_F2: openMenu("users"); break
        case Qt.Key_F3: openMenu("sessions"); break
        case Qt.Key_F4: cycleLayout(); break
        case Qt.Key_F10: openMenu("power"); break
        case Qt.Key_Escape:
            if (menuKind)
                closeMenu()
            else if (password.text.length)
                password.clear()
            break
        case Qt.Key_Tab: case Qt.Key_Down: focusStep(1); break
        case Qt.Key_Backtab: case Qt.Key_Up: focusStep(-1); break
        case Qt.Key_Return: case Qt.Key_Enter:
            // Enter logs in from every field; only the Power button opens its menu instead.
            if (powerButton.activeFocus)
                openMenu("power")
            else
                login()
            break
        default: {
            const t = event.text || ""
            if (!menuKind && t.length === 1 && t >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier))) {
                const target = needsPassword ? password : (manualUser ? userInput : null)
                if (target && !target.input.activeFocus) {
                    target.input.forceActiveFocus()
                    target.input.insert(target.input.cursorPosition, t)
                    break
                }
            }
            event.accepted = false
            return
        }
        }
        event.accepted = true
    }

    // ── layout ────────────────────────────────────────────────────────────
    StatusBar {
        id: status
        ui: screen.ui
        visible: screen.statusPosition !== "none" && !screen.ui.nvim
        width: parent.width
        y: screen.statusPosition === "top" ? 0 : parent.height - height
        z: 2
        leftSegments: [
            { text: screen.hostName, fg: screen.ui.accentText, bg: screen.ui.accent, bold: true },
            { text: screen.session ? screen.session.name : "", fg: screen.ui.muted, bg: screen.ui.surface }
        ]
        centerText: qsTr("F1 help  F2 user  F3 session%1  F10 power")
                .arg(screen.layouts.length > 1 ? qsTr("  F4 layout") : "")
        rightSegments: {
            const segs = []
            if (screen.capsLock)
                segs.push({ text: "CAPS", fg: screen.ui.accentText, bg: screen.ui.warning, bold: true })
            if (screen.numLock)
                segs.push({ text: "NUM", fg: screen.ui.muted, bg: screen.ui.surface })
            if (screen.layoutName)
                segs.push({ text: screen.layoutName, fg: screen.ui.text, bg: screen.ui.surface })
            if (screen.clockStyle !== "big" && screen.statusDateFormat !== "none")
                segs.push({ text: Qt.locale().toString(screen.now, screen.statusDateFormat), fg: screen.ui.muted, bg: screen.ui.base })
            if (screen.statusTimeFormat !== "none")
                segs.push({ text: Qt.locale().toString(screen.now, screen.statusTimeFormat), fg: screen.ui.accentText, bg: screen.ui.accent, bold: true })
            return segs
        }
    }

    // ── nvim style: buffer line, status line, command line ───────────────
    Rectangle {
        id: bufferLine
        visible: screen.ui.nvim
        width: parent.width
        height: screen.ui.ch
        color: screen.ui.base
        z: 2
        Rectangle {
            id: tab
            width: tabText.x + tabText.implicitWidth + 2 * screen.ui.cw
            height: parent.height
            color: screen.ui.surface
            Rectangle { width: Math.max(2, Math.round(screen.ui.cw / 4)); height: parent.height; color: screen.ui.accent }
            Txt {
                id: tabText
                ui: screen.ui
                x: 2 * screen.ui.cw
                text: (screen.ui.icons ? "\uf120  " : "") + screen.windowTitle
                font: screen.ui.fontBold
            }
        }
        Txt {
            ui: screen.ui
            x: parent.width - implicitWidth - 2 * screen.ui.cw
            text: (screen.ui.icons ? "\uf108  " : "") + screen.hostName
            color: screen.ui.muted
        }
    }

    Lualine {
        id: lualine
        ui: screen.ui
        visible: screen.ui.nvim
        width: parent.width
        y: parent.height - 2 * screen.ui.ch
        z: 2
        leftSegments: [
            { text: screen.modeName, fg: screen.ui.accentText, bg: screen.modeColor, bold: true },
            { text: screen.hostName, fg: screen.ui.accent, bg: screen.ui.dim },
            { text: screen.session ? screen.session.name : "", fg: screen.ui.muted, bg: screen.ui.base }
        ]
        rightSegments: {
            const segs = []
            if (screen.capsLock)
                segs.push({ text: "CAPS", fg: screen.ui.accentText, bg: screen.ui.warning, bold: true })
            if (screen.numLock)
                segs.push({ text: "NUM", fg: screen.ui.muted, bg: screen.ui.base })
            if (screen.layoutName)
                segs.push({ text: screen.layoutName, fg: screen.ui.text, bg: screen.ui.base })
            if (screen.statusDateFormat !== "none")
                segs.push({ text: Qt.locale().toString(screen.now, screen.statusDateFormat), fg: screen.ui.accent, bg: screen.ui.dim })
            if (screen.statusTimeFormat !== "none")
                segs.push({ text: (screen.ui.icons ? "\uf017 " : "") + Qt.locale().toString(screen.now, screen.statusTimeFormat),
                            fg: screen.ui.accentText, bg: screen.modeColor, bold: true })
            return segs
        }
    }

    Item {
        id: commandLine
        visible: screen.ui.nvim
        width: parent.width
        height: screen.ui.ch
        y: parent.height - height
        z: 2
        Txt {
            id: cmdSpinner
            property int frame: 0
            readonly property string frames: "|/-\\"
            ui: screen.ui
            x: screen.ui.cw
            visible: screen.messageKind === "busy"
            text: frames[frame]
            color: screen.ui.accent
            font: screen.ui.fontBold
            Timer {
                interval: 100
                repeat: true
                running: cmdSpinner.visible
                onTriggered: cmdSpinner.frame = (cmdSpinner.frame + 1) % 4
            }
        }
        Txt {
            ui: screen.ui
            x: (cmdSpinner.visible ? 3 : 1) * screen.ui.cw
            width: Math.max(0, cmdHints.x - x - screen.ui.cw)
            elide: Text.ElideRight
            // The way Neovim words it: errors as E: ..., the mode as -- INSERT --.
            text: screen.messageKind === "error" ? "E: " + screen.message
                : screen.message ? screen.message
                : screen.modeName === "INSERT" ? "-- INSERT --" : ""
            font: screen.messageKind === "error" || !screen.message ? screen.ui.fontBold : screen.ui.font
            color: ({
                error: screen.ui.error, warn: screen.ui.warning, ok: screen.ui.success,
                busy: screen.ui.muted, info: screen.ui.text
            })[screen.messageKind] || screen.ui.text
        }
        Txt {
            id: cmdHints
            ui: screen.ui
            x: parent.width - implicitWidth - 2 * screen.ui.cw
            text: qsTr("F1 help  F2 user  F3 session%1  F10 power")
                    .arg(screen.layouts.length > 1 ? qsTr("  F4 layout") : "")
            color: screen.ui.dim
        }
    }

    Item {
        id: stage
        readonly property int barTop: screen.ui.nvim ? bufferLine.height
                                    : status.visible && screen.statusPosition === "top" ? status.height : 0
        readonly property int barBottom: screen.ui.nvim ? 2 * screen.ui.ch
                                       : status.visible && screen.statusPosition !== "top" ? status.height : 0
        y: barTop
        width: parent.width
        height: parent.height - barTop - barBottom

        Column {
            id: column
            readonly property real free: stage.height - height
            x: Math.round((stage.width - width) / 2)
            y: Math.round(Math.max(screen.ui.ch, free * screen.verticalPosition))
            spacing: 0

            BigClock {
                id: bigClock
                ui: screen.ui
                visible: screen.clockStyle === "big"
                anchors.horizontalCenter: parent.horizontalCenter
                now: screen.now
                format: screen.clockFormat
            }
            Item { width: 1; height: screen.ui.ch; visible: bigClock.visible }
            Txt {
                ui: screen.ui
                visible: screen.clockStyle === "small"
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.locale().toString(screen.now, screen.clockFormat)
                font: screen.ui.fontBold
                color: screen.ui.accent
            }
            Txt {
                ui: screen.ui
                visible: screen.clockStyle !== "none" && screen.dateFormat !== "none"
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.locale().toString(screen.now, screen.dateFormat)
                color: screen.ui.text
            }
            Item { width: 1; height: 2 * screen.ui.ch; visible: screen.clockStyle !== "none" }

            Frame {
                id: win
                ui: screen.ui
                cols: screen.windowCols
                rows: plain ? 8 : 12
                plain: screen.ui.nvim
                // Rows of the fields, the message and the buttons.
                readonly property var rowsAt: plain ? ({ user: 0, password: 2, session: 4, message: 5, buttons: 6 })
                                                    : ({ user: 2, password: 4, session: 6, message: 8, buttons: 10 })
                anchors.horizontalCenter: parent.horizontalCenter
                title: screen.windowTitle
                titleRight: screen.hostName
                separators: [9]
                active: !screen.menuKind
                borderColor: screen.flash ? screen.ui.error : (active ? screen.ui.borderFocus : screen.ui.border)
                titleColor: screen.flash ? screen.ui.error : (active ? screen.ui.accent : screen.ui.muted)

                readonly property int labelX: (plain ? 2 : 3) * screen.ui.cw
                readonly property int fieldX: (plain ? 16 : 14) * screen.ui.cw
                readonly property int fieldW: (cols - (plain ? 18 : 17)) * screen.ui.cw

                component RowLabel: Txt {
                    property Item field
                    ui: screen.ui
                    x: win.labelX
                    color: field && field.activeFocus ? screen.ui.accent : screen.ui.muted
                    font: field && field.activeFocus ? screen.ui.fontBold : screen.ui.font
                    Txt {
                        ui: screen.ui
                        x: -2 * screen.ui.cw
                        text: "▶"
                        visible: parent.field && parent.field.activeFocus && !win.plain
                        color: screen.ui.accent
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (parent.field && parent.field.visible) parent.field.forceActiveFocus()
                    }
                }

                // user
                RowLabel {
                    y: win.rowsAt.user * screen.ui.ch
                    text: screen.rowLabel("\uf007", qsTr("user"))
                    field: userInput.visible ? userInput : userSelect
                }
                SelectField {
                    id: userSelect
                    ui: screen.ui
                    visible: !screen.manualUser
                    x: win.fieldX
                    y: win.rowsAt.user * screen.ui.ch
                    width: win.fieldW
                    text: screen.userLabel(screen.user)
                    index: screen.userIndex
                    count: users.count
                    onStepped: d => screen.stepUser(d)
                    onOpened: screen.openMenu("users")
                }
                InputField {
                    id: userInput
                    ui: screen.ui
                    visible: screen.manualUser
                    x: win.fieldX
                    y: win.rowsAt.user * screen.ui.ch
                    width: win.fieldW
                    echo: "normal"
                    placeholder: qsTr("user name")
                    onAccepted: screen.login()
                    onTextChanged: if (screen.messageKind === "error" || screen.messageKind === "warn") screen.say("", "info")
                }

                // password
                RowLabel {
                    y: win.rowsAt.password * screen.ui.ch
                    text: screen.rowLabel("\uf023", qsTr("password"))
                    field: password
                    color: !screen.needsPassword ? screen.ui.dim
                         : password.activeFocus ? screen.ui.accent : screen.ui.muted
                }
                InputField {
                    id: password
                    ui: screen.ui
                    visible: screen.needsPassword
                    x: win.fieldX
                    y: win.rowsAt.password * screen.ui.ch
                    width: win.fieldW
                    echo: screen.passwordEcho
                    maskChar: screen.passwordChar
                    badge: screen.capsLock ? "CAPS" : ""
                    onAccepted: screen.login()
                    onTextChanged: if (text.length && screen.messageKind === "error") screen.say("", "info")
                }
                Rectangle {
                    visible: !screen.needsPassword
                    x: win.fieldX
                    y: win.rowsAt.password * screen.ui.ch
                    width: win.fieldW
                    height: screen.ui.ch
                    color: screen.ui.field
                    Txt {
                        ui: screen.ui
                        x: screen.ui.cw
                        text: qsTr("not needed")
                        color: screen.ui.dim
                    }
                }

                // session
                RowLabel {
                    y: win.rowsAt.session * screen.ui.ch
                    text: screen.rowLabel("\uf108", qsTr("session"))
                    field: sessionSelect
                }
                SelectField {
                    id: sessionSelect
                    ui: screen.ui
                    x: win.fieldX
                    y: win.rowsAt.session * screen.ui.ch
                    width: win.fieldW
                    text: screen.session ? screen.session.name : qsTr("(no sessions)")
                    index: screen.sessionIndex
                    count: sessions.count
                    onStepped: d => screen.stepSession(d)
                    onOpened: screen.openMenu("sessions")
                }

                // message line
                Item {
                    visible: !win.plain          // the nvim style shows messages on its command line
                    x: 2 * screen.ui.cw
                    y: win.rowsAt.message * screen.ui.ch
                    width: win.width - 4 * screen.ui.cw
                    height: screen.ui.ch

                    Txt {
                        id: spinner
                        property int frame: 0
                        readonly property string frames: "|/-\\"
                        ui: screen.ui
                        visible: screen.messageKind === "busy"
                        anchors.right: messageText.left
                        anchors.rightMargin: screen.ui.cw
                        text: frames[frame]
                        color: screen.ui.accent
                        font: screen.ui.fontBold
                        Timer {
                            interval: 100
                            repeat: true
                            running: spinner.visible
                            onTriggered: spinner.frame = (spinner.frame + 1) % 4
                        }
                    }
                    Txt {
                        id: messageText
                        ui: screen.ui
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(implicitWidth, parent.width - 4 * screen.ui.cw)
                        elide: Text.ElideRight
                        text: screen.messageKind === "error" ? "× " + screen.message
                            : screen.messageKind === "ok" ? "● " + screen.message
                            : screen.message
                        font: screen.messageKind === "error" ? screen.ui.fontBold : screen.ui.font
                        color: ({
                            error: screen.ui.error, warn: screen.ui.warning, ok: screen.ui.success,
                            busy: screen.ui.muted, info: screen.ui.text
                        })[screen.messageKind] || screen.ui.text
                    }
                }

                // buttons: side by side in the dialog, rows of the dashboard in the nvim style
                Grid {
                    y: win.rowsAt.buttons * screen.ui.ch
                    x: win.plain ? 0 : Math.round((win.width - width) / 2)
                    columns: win.plain ? 1 : 2
                    spacing: win.plain ? 0 : 6 * screen.ui.cw
                    TuiButton {
                        id: loginButton
                        ui: screen.ui
                        text: qsTr("Login")
                        hotkey: 0
                        icon: "\uf090"
                        keyHint: "Enter"
                        rowWidth: win.plain ? win.width : 0
                        labelX: win.labelX
                        onClicked: screen.login()
                    }
                    TuiButton {
                        id: powerButton
                        ui: screen.ui
                        visible: screen.powerActions.length > 0
                        text: qsTr("Power")
                        hotkey: 0
                        icon: "\uf011"
                        keyHint: "F10"
                        rowWidth: win.plain ? win.width : 0
                        labelX: win.labelX
                        onClicked: screen.openMenu("power")
                    }
                }
            }
        }
    }

    // Enter also works when keyboard focus has landed on nothing (e.g. the greeter window
    // came up without focusing an item); pop-ups and the Power button handle it themselves.
    Shortcut {
        sequences: ["Return", "Enter"]
        enabled: !screen.menuKind && !powerButton.activeFocus
        onActivated: screen.login()
    }

    // Alt+letter hotkeys, as in dialog(1).
    Shortcut { sequence: "Alt+L"; onActivated: screen.login() }
    Shortcut { sequence: "Alt+P"; onActivated: screen.openMenu("power") }

    // ── pop-ups ───────────────────────────────────────────────────────────
    MouseArea {
        anchors.fill: parent
        visible: screen.menuKind !== ""
        z: 9
        onClicked: screen.closeMenu()
        onWheel: wheel => wheel.accepted = true
    }

    MenuBox {
        id: menu
        ui: screen.ui
        z: 10
        visible: screen.menuKind !== "" && screen.menuKind !== "help"
        title: ({ users: qsTr("user"), sessions: qsTr("session"), power: qsTr("power") })[screen.menuKind] || ""
        items: {
            if (screen.menuKind === "users") {
                const out = []
                for (let i = 0; i < users.count; ++i) {
                    const u = users.objectAt(i)
                    const real = (u.realName || "").trim()
                    out.push({ text: u.name, hint: real !== u.name ? real : "" })
                }
                out.push({ text: qsTr("other…"), hint: "" })
                return out
            }
            if (screen.menuKind === "sessions") {
                const out = []
                for (let i = 0; i < sessions.count; ++i)
                    out.push({ text: sessions.objectAt(i).name, hint: "" })
                return out
            }
            if (screen.menuKind === "power")
                return screen.powerActions
            return []
        }
        minCols: screen.menuKind === "power" ? 24 : Math.min(win.cols - 10, 32)
        maxRows: Math.max(3, Math.min(12, Math.floor(screen.height / screen.ui.ch) - 6))

        // Users and sessions drop down from their field; power is a centred dialog.
        readonly property Item anchorField: screen.menuKind === "users" ? (userInput.visible ? userInput : userSelect)
                                          : screen.menuKind === "sessions" ? sessionSelect
                                          : screen.menuKind === "power" && screen.ui.nvim ? powerButton : null
        x: {
            if (!anchorField)
                return Math.round((screen.width - width) / 2)
            const p = anchorField.mapToItem(screen, 0, 0)
            return Math.min(screen.width - width - 3 * screen.ui.cw, p.x - screen.ui.cw)
        }
        y: {
            if (!anchorField)
                return Math.round((screen.height - height) / 2)
            const p = anchorField.mapToItem(screen, 0, 0)
            const below = p.y + screen.ui.ch
            return below + height + screen.ui.ch <= screen.height ? below : Math.max(0, p.y - height)
        }

        onPicked: i => screen.pick(i)
        onCanceled: screen.closeMenu()
    }

    FocusScope {
        id: help
        z: 10
        visible: screen.menuKind === "help"
        width: helpFrame.width
        height: helpFrame.height
        x: Math.round((screen.width - width) / 2)
        y: Math.round((screen.height - height) / 2)

        readonly property var lines: [
            ["Tab ↓ / S-Tab ↑", qsTr("next / previous field")],
            ["← →", qsTr("change user or session")],
            ["Space", qsTr("open the list")],
            ["Enter", qsTr("log in, from any field")],
            ["Ctrl+U  Ctrl+W", qsTr("clear password / word")],
            ["Esc", qsTr("clear password, close pop-up")],
            ["F2 / F3", qsTr("user / session list")],
            ["F4", qsTr("next keyboard layout")],
            ["F10  Alt+P", qsTr("power menu")]
        ]

        Frame {
            id: helpFrame
            ui: screen.ui
            cols: 54
            rows: help.lines.length + 4
            title: qsTr("keys")
            footer: qsTr("any key closes")
            active: help.activeFocus

            Repeater {
                model: help.lines
                Item {
                    required property var modelData
                    required property int index
                    y: (index + 2) * screen.ui.ch
                    Txt {
                        ui: screen.ui
                        x: 3 * screen.ui.cw
                        text: parent.modelData[0]
                        color: screen.ui.accent
                        font: screen.ui.fontBold
                    }
                    Txt {
                        ui: screen.ui
                        x: 21 * screen.ui.cw
                        text: parent.modelData[1]
                    }
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: screen.closeMenu()
        }
        Keys.onPressed: event => {
            screen.closeMenu()
            event.accepted = true
        }
    }
}
