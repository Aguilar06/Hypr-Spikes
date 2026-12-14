import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#09080d"

    // ------------------------------------------------------------------------
    // Dynamic Liquid-Chrome Style & Palette (reads theme.conf Style=<finish>)
    // ------------------------------------------------------------------------
    readonly property string rawStyle: (typeof config !== "undefined" && config.Style) ? String(config.Style) : "chrome"
    readonly property string currentStyle: {
        const s = rawStyle.trim().toLowerCase().replace(/-/g, "_");
        if (palettes[s]) return s;
        if (s === "bordeaux_velvet") return "bordeaux";
        if (s === "aubergine_velvet" || s === "berenjena" || s === "purple" || s === "morado" || s === "violet") return "aubergine";
        if (s === "sapphire" || s === "zafiro" || s === "blue" || s === "azul" || s === "cobalt") return "dark_sapphire";
        return "chrome";
    }

    readonly property var palettes: ({
        chrome: {
            fgBright:    "#f2f0f8",
            fgMain:      "#ccc9d6",
            fgMuted:     "#9a95a8",
            fgDim:       "#6c687a",
            accent:      "#c8282e",
            accentSoft:  "#e8666e",
            accentGlow:  "#48c8282e",
            warnColor:   "#e2ba5e"
        },
        dark_chrome: {
            fgBright:    "#e6e8f2",
            fgMain:      "#b6bac8",
            fgMuted:     "#82889b",
            fgDim:       "#5a6070",
            accent:      "#b4242c",
            accentSoft:  "#dc5a64",
            accentGlow:  "#42b4242c",
            warnColor:   "#c8a862"
        },
        bordeaux: {
            fgBright:    "#f6e6e8",
            fgMain:      "#d6babf",
            fgMuted:     "#a8868c",
            fgDim:       "#785a60",
            accent:      "#a8323d",
            accentSoft:  "#ef8a94",
            accentGlow:  "#50a8323d",
            warnColor:   "#e6a4ac"
        },
        gold: {
            fgBright:    "#fbf4e2",
            fgMain:      "#dfd0ae",
            fgMuted:     "#ae9d78",
            fgDim:       "#786b50",
            accent:      "#d6a33e",
            accentSoft:  "#ffe194",
            accentGlow:  "#48d6a33e",
            warnColor:   "#f5cf72"
        },
        cyber_pink: {
            fgBright:    "#fcecf6",
            fgMain:      "#dfb8d4",
            fgMuted:     "#ab82a1",
            fgDim:       "#74546d",
            accent:      "#e63292",
            accentSoft:  "#ff78c8",
            accentGlow:  "#4de63292",
            warnColor:   "#6ee7ff"
        },
        iridescent: {
            fgBright:    "#f0f2ff",
            fgMain:      "#c8cce6",
            fgMuted:     "#9096b8",
            fgDim:       "#606684",
            accent:      "#8e5cff",
            accentSoft:  "#7de8ff",
            accentGlow:  "#488e5cff",
            warnColor:   "#7de8ff"
        },
        aubergine: {
            fgBright:    "#f0e4f2",
            fgMain:      "#cdb8cf",
            fgMuted:     "#9a7c9e",
            fgDim:       "#68506c",
            accent:      "#7d3480",
            accentSoft:  "#c27ac4",
            accentGlow:  "#507d3480",
            warnColor:   "#cfa0d2"
        },
        dark_sapphire: {
            fgBright:    "#e4ecf8",
            fgMain:      "#b4c4de",
            fgMuted:     "#7a91b8",
            fgDim:       "#4c6186",
            accent:      "#1e52b8",
            accentSoft:  "#6c9ef0",
            accentGlow:  "#501e52b8",
            warnColor:   "#8cb6f5"
        }
    })

    readonly property var pal: palettes[currentStyle] || palettes.chrome
    readonly property string themeDir: "assets/themes/" + currentStyle + "/"
    readonly property string fontDisplay: (typeof config !== "undefined" && config.FontDisplay) ? config.FontDisplay : "Cinzel"
    readonly property string fontBody:    (typeof config !== "undefined" && config.FontBody)    ? config.FontBody    : "Cormorant Garamond"
    readonly property string fontInput:   (typeof config !== "undefined" && config.FontInput)   ? config.FontInput   : "EB Garamond"
    readonly property string fontIcon:    (typeof config !== "undefined" && config.FontIcon)    ? config.FontIcon    : "MesloLGS Nerd Font"
    readonly property real   blurAmt:     (typeof config !== "undefined" && config.BlurStrength) ? Number(config.BlurStrength) : 0.45

    // ------------------------------------------------------------------------
    // Session & User State
    // ------------------------------------------------------------------------
    property int sessionIndex: (typeof sessionModel !== "undefined" && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : 0
    property int userIndex: (typeof userModel !== "undefined" && userModel.lastIndex >= 0) ? userModel.lastIndex : 0
    property string errorMessage: ""
    property bool loggingIn: false
    property bool sessionPopupOpen: false

    readonly property string currentUserName: {
        if (typeof userModel === "undefined" || userModel.count === 0)
            return "bonga";
        if (userIndex >= 0 && userIndex < userModel.count) {
            const idx = userModel.index(userIndex, 0);
            const name = userModel.data(idx, Qt.UserRole + 1); // NameRole in SDDM UserModel
            if (name && String(name).length > 0)
                return String(name);
        }
        return userModel.lastUser || "bonga";
    }

    readonly property string currentSessionName: {
        if (typeof sessionModel === "undefined" || sessionModel.count === 0)
            return "Hyprland";
        const idx = sessionModel.index(sessionIndex, 0);
        const name = sessionModel.data(idx, Qt.UserRole + 4); // NameRole in SDDM SessionModel
        return (name && String(name).length > 0) ? String(name) : "Hyprland";
    }

    function attemptLogin() {
        if (loggingIn)
            return;
        if (passwordField.text.length === 0) {
            errorMessage = "Introduce tu contraseña";
            shakeAnim.restart();
            return;
        }
        errorMessage = "";
        loggingIn = true;
        if (typeof sddm !== "undefined") {
            sddm.login(currentUserName, passwordField.text, sessionIndex);
        }
    }

    function cycleUser(delta) {
        if (typeof userModel === "undefined" || userModel.count <= 1)
            return;
        userIndex = (userIndex + delta + userModel.count) % userModel.count;
        passwordField.forceActiveFocus();
    }

    function cycleSession(delta) {
        if (typeof sessionModel === "undefined" || sessionModel.count <= 1)
            return;
        sessionIndex = (sessionIndex + delta + sessionModel.count) % sessionModel.count;
    }

    Connections {
        target: typeof sddm !== "undefined" ? sddm : null
        function onLoginFailed() {
            root.loggingIn = false;
            root.errorMessage = "✠ Acceso denegado — contraseña incorrecta";
            passwordField.text = "";
            passwordField.forceActiveFocus();
            shakeAnim.restart();
        }
        function onLoginSucceeded() {
            root.loggingIn = false;
            root.errorMessage = "";
        }
    }

    // ------------------------------------------------------------------------
    // Live Clock (Spanish formatting matching Hyprlock)
    // ------------------------------------------------------------------------
    property var nowDate: new Date()
    readonly property var weekdaysEs: ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
    readonly property var monthsEs: [
        "enero", "febrero", "marzo", "abril", "mayo", "junio",
        "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"
    ]

    function pad2(n) { return n < 10 ? "0" + n : String(n); }
    function timeStr() { return pad2(nowDate.getHours()) + ":" + pad2(nowDate.getMinutes()); }
    function dateStr() {
        const w = weekdaysEs[nowDate.getDay()];
        const capW = w.charAt(0).toUpperCase() + w.slice(1);
        return capW + ", " + nowDate.getDate() + " de " + monthsEs[nowDate.getMonth()];
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.nowDate = new Date()
    }

    // ------------------------------------------------------------------------
    // Cathedral Background + GPU Blur + Obsidian Vignette
    // ------------------------------------------------------------------------
    Image {
        id: bgImage
        anchors.fill: parent
        source: Qt.resolvedUrl((typeof config !== "undefined" && config.Background) ? config.Background : "assets/wallpaper.jpg")
        fillMode: Image.PreserveAspectCrop
        smooth: true
        visible: false
    }

    MultiEffect {
        anchors.fill: bgImage
        source: bgImage
        blurEnabled: true
        blurMax: 32
        blur: root.blurAmt
        brightness: -0.22
        contrast: 0.08
    }

    // Moody obsidian + subtle top/bottom vignette matching Hyprlock
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#a8060509" }
            GradientStop { position: 0.45; color: "#7809080d" }
            GradientStop { position: 1.0; color: "#c4050408" }
        }
    }

    // Clicking empty background closes session popup and returns focus to password field
    MouseArea {
        anchors.fill: parent
        onClicked: {
            root.sessionPopupOpen = false;
            passwordField.forceActiveFocus();
        }
    }

    // ------------------------------------------------------------------------
    // Center Cathedral Sanctuary Column (Mirrors Hyprlock Layout!)
    // ------------------------------------------------------------------------
    Column {
        id: centerCol
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -24
        spacing: 12
        width: 480

        // 1. Top 3D Liquid-Chrome Crown Crest
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 460
            height: 84
            source: Qt.resolvedUrl(root.themeDir + "crest.png")
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
        }

        // 2. Grand Engraved Clock
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.timeStr()
            font.family: root.fontDisplay
            font.pixelSize: 96
            font.bold: true
            font.letterSpacing: 3
            color: root.pal.fgBright
            style: Text.Raised
            styleColor: "#cc000000"
        }

        // 3. Classic Serif Date
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: -12
            text: root.dateStr()
            font.family: root.fontBody
            font.pixelSize: 22
            font.italic: true
            color: root.pal.fgMuted
            style: Text.Raised
            styleColor: "#aa000000"
        }

        // 4. Sculpted 3D Liquid-Chrome Thorn Divider
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 380
            height: 32
            source: Qt.resolvedUrl(root.themeDir + "divider.png")
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
        }

        // 5. User Selector Row
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 14
            topPadding: 4

            Text {
                visible: typeof userModel !== "undefined" && userModel.count > 1
                text: "‹"
                font.family: root.fontDisplay
                font.pixelSize: 18
                color: prevUserMa.containsMouse ? root.pal.fgBright : root.pal.fgMuted
                anchors.verticalCenter: parent.verticalCenter
                MouseArea {
                    id: prevUserMa
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cycleUser(-1)
                }
            }

            Text {
                text: "✠  " + root.currentUserName.toUpperCase() + "  ✠"
                font.family: root.fontDisplay
                font.pixelSize: 14
                font.bold: true
                font.letterSpacing: 2.2
                color: root.pal.fgMain
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                visible: typeof userModel !== "undefined" && userModel.count > 1
                text: "›"
                font.family: root.fontDisplay
                font.pixelSize: 18
                color: nextUserMa.containsMouse ? root.pal.fgBright : root.pal.fgMuted
                anchors.verticalCenter: parent.verticalCenter
                MouseArea {
                    id: nextUserMa
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cycleUser(1)
                }
            }
        }

        // 6. 3D Liquid-Chrome Barbed Password Input Frame
        Item {
            id: inputWrap
            anchors.horizontalCenter: parent.horizontalCenter
            width: 408
            height: 88

            property real shakeX: 0
            transform: Translate { x: inputWrap.shakeX }

            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: inputWrap; property: "shakeX"; to: -10; duration: 45 }
                NumberAnimation { target: inputWrap; property: "shakeX"; to: 10; duration: 55 }
                NumberAnimation { target: inputWrap; property: "shakeX"; to: -7; duration: 50 }
                NumberAnimation { target: inputWrap; property: "shakeX"; to: 5; duration: 45 }
                NumberAnimation { target: inputWrap; property: "shakeX"; to: 0; duration: 45 }
            }

            Image {
                anchors.fill: parent
                source: Qt.resolvedUrl(root.themeDir + "input-frame.png")
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }

            // Inner glowing accent rim when focused / error
            Rectangle {
                anchors.centerIn: parent
                width: 306
                height: 44
                radius: 4
                color: "#780a090e"
                border.width: 1
                border.color: root.errorMessage.length > 0
                    ? root.pal.accentSoft
                    : (passwordField.activeFocus ? root.pal.accent : "#48ffffff")

                TextInput {
                    id: passwordField
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 36
                    verticalAlignment: TextInput.AlignVCenter
                    horizontalAlignment: TextInput.AlignHCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    font.family: root.fontInput
                    font.pixelSize: 17
                    color: root.pal.fgBright
                    selectionColor: root.pal.accent
                    selectedTextColor: "#ffffff"
                    clip: true
                    focus: true
                    enabled: !root.loggingIn

                    Keys.onPressed: (event) => {
                        if (root.loggingIn)
                            return;
                        if (event.key === Qt.Key_F2 || (event.key === Qt.Key_S && (event.modifiers & Qt.AltModifier))) {
                            root.sessionPopupOpen = !root.sessionPopupOpen;
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Tab) {
                            root.sessionPopupOpen = true;
                            root.cycleSession(1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Backtab) {
                            root.sessionPopupOpen = true;
                            root.cycleSession(-1);
                            event.accepted = true;
                        } else if (root.sessionPopupOpen && event.key === Qt.Key_Up) {
                            root.cycleSession(-1);
                            event.accepted = true;
                        } else if (root.sessionPopupOpen && event.key === Qt.Key_Down) {
                            root.cycleSession(1);
                            event.accepted = true;
                        }
                    }
                    Keys.onReturnPressed: (event) => {
                        if (root.sessionPopupOpen) {
                            root.sessionPopupOpen = false;
                            event.accepted = true;
                            return;
                        }
                        root.attemptLogin();
                    }
                    Keys.onEnterPressed: (event) => {
                        if (root.sessionPopupOpen) {
                            root.sessionPopupOpen = false;
                            event.accepted = true;
                            return;
                        }
                        root.attemptLogin();
                    }
                    Keys.onEscapePressed: (event) => {
                        if (root.sessionPopupOpen) {
                            root.sessionPopupOpen = false;
                            event.accepted = true;
                            return;
                        }
                        passwordField.text = "";
                        root.errorMessage = "";
                    }

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: root.loggingIn ? "Verificando..." : "†  Contraseña..."
                        font.family: root.fontInput
                        font.pixelSize: 15
                        font.italic: true
                        color: root.pal.fgMuted
                        visible: passwordField.text.length === 0
                    }
                }

                // Subtle submit sigil button inside right edge
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: "↵"
                    font.family: root.fontDisplay
                    font.pixelSize: 16
                    color: enterMa.containsMouse ? root.pal.fgBright : root.pal.fgMuted
                    MouseArea {
                        id: enterMa
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.attemptLogin()
                    }
                }
            }
        }

        // 7. CapsLock & Error Status Feedback
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            height: 22
            text: {
                if (root.errorMessage.length > 0)
                    return root.errorMessage;
                if (typeof keyboard !== "undefined" && keyboard.capsLock)
                    return "▲  Bloq Mayús activado";
                return "";
            }
            font.family: root.fontBody
            font.pixelSize: 15
            font.italic: true
            color: root.errorMessage.length > 0 ? root.pal.accentSoft : root.pal.warnColor
        }
    }

    // ------------------------------------------------------------------------
    // Floating Session Selector Popup (9-slice Liquid Chrome card)
    // ------------------------------------------------------------------------
    Item {
        id: sessionPopup
        visible: root.sessionPopupOpen && typeof sessionModel !== "undefined" && sessionModel.count > 0
        width: 240
        height: Math.min(260, sessionListCol.implicitHeight + 36)
        anchors.left: parent.left
        anchors.leftMargin: 28
        anchors.bottom: bottomBar.top
        anchors.bottomMargin: 10
        z: 20

        BorderImage {
            anchors.fill: parent
            source: Qt.resolvedUrl(root.themeDir + "card-frame.png")
            border { left: 44; right: 44; top: 44; bottom: 44 }
            smooth: true
        }

        Column {
            id: sessionListCol
            anchors.fill: parent
            anchors.margins: 18
            spacing: 6

            Repeater {
                model: typeof sessionModel !== "undefined" ? sessionModel : 0
                delegate: Item {
                    required property int index
                    required property var model
                    width: sessionListCol.width
                    height: 30

                    BorderImage {
                        anchors.fill: parent
                        source: (sessItemMa.containsMouse || index === root.sessionIndex)
                            ? Qt.resolvedUrl(root.themeDir + "button-frame-hover.png")
                            : Qt.resolvedUrl(root.themeDir + "button-frame.png")
                        border { left: 22; right: 22; top: 10; bottom: 10 }
                        smooth: true
                    }

                    Text {
                        anchors.centerIn: parent
                        text: model.name || "Sesión"
                        font.family: root.fontDisplay
                        font.pixelSize: 12
                        color: (sessItemMa.containsMouse || index === root.sessionIndex) ? "#ffffff" : root.pal.fgMain
                    }

                    MouseArea {
                        id: sessItemMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.sessionIndex = index;
                            root.sessionPopupOpen = false;
                            passwordField.forceActiveFocus();
                        }
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------------------
    // Bottom Gothic Chrome Dock: Session (Left) · Signature (Center) · Power (Right)
    // ------------------------------------------------------------------------
    Item {
        id: bottomBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28
        height: 36

        // Session Selector Button (Bottom Left)
        Item {
            id: sessionBtn
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(138, sessionBtnLbl.implicitWidth + 40)
            height: 34

            BorderImage {
                anchors.fill: parent
                source: (sessionBtnMa.containsMouse || root.sessionPopupOpen)
                    ? Qt.resolvedUrl(root.themeDir + "button-frame-hover.png")
                    : Qt.resolvedUrl(root.themeDir + "button-frame.png")
                border { left: 22; right: 22; top: 10; bottom: 10 }
                smooth: true
            }

            Text {
                id: sessionBtnLbl
                anchors.centerIn: parent
                text: "✠  " + root.currentSessionName
                font.family: root.fontDisplay
                font.pixelSize: 12
                font.letterSpacing: 0.8
                color: (sessionBtnMa.containsMouse || root.sessionPopupOpen) ? "#ffffff" : root.pal.fgMain
            }

            MouseArea {
                id: sessionBtnMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.sessionPopupOpen = !root.sessionPopupOpen
            }
        }

        // Sanctuary Signature (Bottom Center — matching Hyprlock)
        Text {
            anchors.centerIn: parent
            text: "SANTUARIO  ·  " + root.currentUserName.toUpperCase()
            font.family: root.fontDisplay
            font.pixelSize: 13
            font.letterSpacing: 2.0
            color: root.pal.fgDim
        }

        // Power Actions (Bottom Right)
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Repeater {
                model: [
                    { icon: "\uf186", label: "Suspender", action: "suspend", danger: false },
                    { icon: "\uf2f1", label: "Reiniciar", action: "reboot",  danger: false },
                    { icon: "\uf011", label: "Apagar",    action: "poweroff", danger: true }
                ]
                delegate: Item {
                    required property var modelData
                    width: Math.max(104, pwrRow.implicitWidth + 32)
                    height: 34

                    BorderImage {
                        anchors.fill: parent
                        source: pwrMa.containsMouse
                            ? Qt.resolvedUrl(root.themeDir + "button-frame-hover.png")
                            : Qt.resolvedUrl(root.themeDir + "button-frame.png")
                        border { left: 22; right: 22; top: 10; bottom: 10 }
                        smooth: true
                    }

                    Row {
                        id: pwrRow
                        anchors.centerIn: parent
                        spacing: 7

                        Text {
                            text: modelData.icon
                            font.family: root.fontIcon
                            font.pixelSize: 12
                            anchors.verticalCenter: parent.verticalCenter
                            color: pwrMa.containsMouse
                                ? (modelData.danger ? root.pal.accentSoft : "#ffffff")
                                : (modelData.danger ? root.pal.accent : root.pal.fgMuted)
                        }

                        Text {
                            text: modelData.label
                            font.family: root.fontDisplay
                            font.pixelSize: 11
                            font.letterSpacing: 0.6
                            anchors.verticalCenter: parent.verticalCenter
                            color: pwrMa.containsMouse
                                ? (modelData.danger ? root.pal.accentSoft : "#ffffff")
                                : root.pal.fgMain
                        }
                    }

                    MouseArea {
                        id: pwrMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (typeof sddm === "undefined") return;
                            if (modelData.action === "suspend" && sddm.canSuspend) sddm.suspend();
                            else if (modelData.action === "reboot" && sddm.canReboot) sddm.reboot();
                            else if (modelData.action === "poweroff" && sddm.canPowerOff) sddm.powerOff();
                        }
                    }
                }
            }
        }
    }

    Component.onCompleted: passwordField.forceActiveFocus()
}
