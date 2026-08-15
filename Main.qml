import QtQuick 2.15
import QtQuick.Layouts 1.15
import QtQuick.Controls 2.15
import QtGraphicalEffects 1.15
import "components"

Rectangle {
    id: container
    width: 1920
    height: 1080
    color: "black"
    focus: true

    // State Management
    property bool isUnlocked: false
    property color finalClockColor: "transparent"
    property bool readyToReveal: false

    // MASTER INDICES
    property int userIdx: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIdx: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool sessionDropdownOpen: false

    function cleanSessionName(name) {
        if (!name) return ""
        var lastSlash = name.lastIndexOf("/")
        var base = (lastSlash !== -1) ? name.substring(lastSlash + 1) : name
        return base.replace(".desktop", "").replace(/[-_]/g, " ").replace(/\w\S*/g, function(txt){
            return txt.charAt(0).toUpperCase() + txt.substr(1).toLowerCase();
        });
    }

    function activeSessionName() {
        try {
            if (sessionModel && sessionModel.count > 0) {
                var idx = sessionModel.index(container.sessionIdx, 0)
                var n = sessionModel.data(idx, Qt.UserRole + 4) || sessionModel.data(idx, Qt.DisplayRole)
                if (n) return cleanSessionName(n)
            }
        } catch(e) {}
        return "SESSION"
    }

    Component.onCompleted: {
        if (userModel.lastIndex >= 0) userIdx = userModel.lastIndex
        if (sessionModel.lastIndex >= 0) sessionIdx = sessionModel.lastIndex
    }

    FontLoader { id: ndotFont; source: "assets/fonts/Ndot-57-Aligned.ttf"; }
    FontLoader { id: symbolFont; source: "assets/fonts/SymbolsNerdFont.ttf" }
    property string globalFont: ndotFont.status == FontLoader.Ready ? ndotFont.name : "monospace"

    Image {
        id: bgSource
        anchors.fill: parent
        source: config.background || "assets/images/background.jpg"
        fillMode: Image.PreserveAspectCrop
        visible: false
        onStatusChanged: if (status == Image.Ready) brightnessTimer.start()
    }

    FastBlur {
        anchors.fill: bgSource
        source: bgSource
        radius: 48
    }

    Timer { id: brightnessTimer; interval: 800; onTriggered: brightnessCanvas.requestPaint() }

    Canvas {
        id: brightnessCanvas
        width: 20; height: 20; visible: false
        renderTarget: Canvas.Image
        onPaint: {
            var ctx = getContext("2d")
            ctx.drawImage(bgSource, 0, 0, width, height)
            var data = ctx.getImageData(0, 0, width, height).data
            var r = 0, g = 0, b = 0
            for (var i = 0; i < data.length; i += 4) { r += data[i]; g += data[i+1]; b += data[i+2] }
            var luminance = (0.299 * (r/(data.length/4)) + 0.587 * (g/(data.length/4)) + 0.114 * (b/(data.length/4))) / 255

            // 1. STEP ONE: CALCULATE AND ASSIGN COLOR
            container.finalClockColor = (luminance > 0.5) ? "black" : "white"
            console.log("Calculated Color: " + container.finalClockColor)

            // 2. STEP TWO: WAIT FOR PROPERTY TO SETTLE BEFORE REVEAL
            revealTimer.start()
        }
    }

    Timer {
        id: revealTimer
        interval: 800 // Increased delay for a more cinematic reveal
        onTriggered: container.readyToReveal = true
    }

    Rectangle {
        anchors.fill: parent; color: "black"; opacity: container.isUnlocked ? 0.45 : 0.15
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }

    MouseArea { anchors.fill: parent; onClicked: container.isUnlocked = true; enabled: !container.isUnlocked }
    Keys.onPressed: (event) => {
        if (!container.isUnlocked) {
            container.isUnlocked = true;
            event.accepted = true;
        }
    }

    // THE CLOCK
    Clock {
        id: clock
        anchors.top: parent.top; anchors.left: parent.left; anchors.margins: 80
        symbolFontName: symbolFont.name; fontName: container.globalFont
        textColor: container.finalClockColor

        visible: container.readyToReveal
        opacity: visible ? (container.isUnlocked ? 0.4 : 1.0) : 0.0

        Behavior on opacity {
            NumberAnimation {
                duration: 1200;
                easing.type: Easing.OutQuint
            }
        }
        Behavior on scale { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
    }

    LoginPanel {
        id: loginPanel
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 82; width: 430
        fontName: container.globalFont; textColor: "white"
        userIndex: container.userIdx; sessionIndex: container.sessionIdx
        onUserSelected: container.userIdx = index
        opacity: container.isUnlocked ? 1.0 : 0.0; visible: opacity > 0; scale: container.isUnlocked ? 1.0 : 0.95
        Behavior on opacity { NumberAnimation { duration: 350 } }
        Behavior on scale { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
        onVisibleChanged: if (visible) focusTimer.start(); else { loginPanel.reset(); container.sessionDropdownOpen = false }
    }

    Item {
        id: sessionSelector
        width: 240; height: sessionDropdown.open ? sessionDropdown.height + sessionButton.height + 10 : sessionButton.height
        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 50
        opacity: container.readyToReveal ? (container.isUnlocked ? 0.5 : 1.0) : 0.0; visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 350 } }

        Rectangle {
            id: sessionDropdown
            property bool open: container.sessionDropdownOpen
            width: parent.width; height: Math.min(200, (sessionModel ? sessionModel.count : 0) * 50 + 20)
            anchors.left: parent.left; anchors.bottom: sessionButton.top; anchors.bottomMargin: 10
            visible: open; z: 100
            color: Qt.rgba(0, 0, 0, 0.9); radius: 24; border.color: Qt.rgba(255, 255, 255, 0.15)
            ListView {
                id: sessionList; anchors.fill: parent; anchors.margins: 10; model: sessionModel; clip: true; focus: sessionDropdown.open
                currentIndex: container.sessionIdx; highlightFollowsCurrentItem: true
                highlight: Item { width: sessionList.width; height: 50; Rectangle { width: 6; height: 6; radius: 3; color: "#D71921"; anchors.left: parent.left; anchors.leftMargin: 15; anchors.verticalCenter: parent.verticalCenter } }
                Keys.onUpPressed: decrementCurrentIndex(); Keys.onDownPressed: incrementCurrentIndex()
                Keys.onReturnPressed: { container.sessionIdx = currentIndex; container.sessionDropdownOpen = false; loginPanel.focusPassword() }
                delegate: MouseArea {
                    width: sessionList.width; height: 50; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { container.sessionIdx = index; container.sessionDropdownOpen = false; loginPanel.focusPassword() }
                    onEntered: sessionList.currentIndex = index
                    Text { anchors.centerIn: parent; text: container.cleanSessionName(model.name || model.display || "SESSION").toUpperCase(); font.family: container.globalFont; font.pixelSize: 14; color: sessionList.currentIndex === index ? "#D71921" : Qt.rgba(255, 255, 255, 0.6) }
                }
            }
        }

        MouseArea {
            id: sessionButton
            width: parent.width; height: 44
            anchors.left: parent.left; anchors.bottom: parent.bottom
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: container.sessionDropdownOpen = !container.sessionDropdownOpen
            Rectangle {
                anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.55); radius: 22; border.color: Qt.rgba(255, 255, 255, 0.18)
                RowLayout {
                    anchors.centerIn: parent; spacing: 8
                    Text { text: container.activeSessionName().toUpperCase(); font.family: container.globalFont; font.pixelSize: 12; color: "white"; opacity: 0.75 }
                    Text { text: "▾"; color: "white"; font.pixelSize: 10; opacity: 0.45 }
                }
            }
        }
    }

    Connections { target: sddm; function onLoginFailed() { loginPanel.triggerError() } }
    Timer { id: focusTimer; interval: 100; onTriggered: loginPanel.focusPassword() }

    PowerMenu {
        id: powerMenu
        anchors.bottom: parent.bottom; anchors.right: parent.right; anchors.margins: 50
        symbolFontName: symbolFont.name; fontName: container.globalFont; textColor: "white"
        opacity: container.isUnlocked ? 0.5 : 1.0; Behavior on opacity { NumberAnimation { duration: 400 } }
    }

    Text {
        text: "PRESS ANY KEY TO UNLOCK"; font.family: container.globalFont; font.pixelSize: 14; font.letterSpacing: 1
        color: "white"
        visible: container.readyToReveal
        opacity: visible ? (container.isUnlocked ? 0.0 : 0.6) : 0.0
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottomMargin: 40
        Behavior on opacity { NumberAnimation { duration: 1000 } }
    }

    Keys.onEscapePressed: { container.isUnlocked = false; container.focus = true; }
}
