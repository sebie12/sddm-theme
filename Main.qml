import QtQuick
import QtQuick.Layouts
import "components"

Rectangle {
    id: container
    width: 1920
    height: 1080
    color: "black"
    focus: true

    // State Management
    property color finalClockColor: "transparent"
    property color accentColor: "#52525b"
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
                const idx = sessionModel.index(container.sessionIdx, 0)
                const n = sessionModel.data(idx, Qt.UserRole + 4) || sessionModel.data(idx, Qt.DisplayRole)
                if (n) return cleanSessionName(n)
            }
        } catch(e) {}
        return "SESSION"
    }

    Component.onCompleted: {
        if (userModel.lastIndex >= 0) userIdx = userModel.lastIndex
        if (sessionModel.lastIndex >= 0) sessionIdx = sessionModel.lastIndex
        focusTimer.start()
    }

    FontMetrics { id: systemFont }
    property string globalFont: systemFont.font.family

    FontLoader { id: sfDisplayBold; source: "assets/fonts/SF-Pro-Display-Bold.otf" }
    FontLoader { id: sfDisplayRegular; source: "assets/fonts/SF-Pro-Display-Regular.otf" }
    FontLoader { id: sfDisplayMedium; source: "assets/fonts/SF-Pro-Display-Medium.otf" }
    property string clockFont: sfDisplayBold.status === FontLoader.Ready ? sfDisplayBold.name : globalFont
    property string dateFont: sfDisplayRegular.status === FontLoader.Ready ? sfDisplayRegular.name : globalFont

    Image {
        id: bgSource
        anchors.fill: parent
        source: config.background || "assets/images/image.png"
        fillMode: Image.PreserveAspectCrop
        onStatusChanged: if (status == Image.Ready) brightnessTimer.start()
    }

    Timer { id: brightnessTimer; interval: 100; onTriggered: brightnessCanvas.requestPaint() }

    Canvas {
        id: brightnessCanvas
        width: 20; height: 20; visible: false
        renderTarget: Canvas.Image
        onPaint: {
            var ctx = getContext("2d")
            ctx.drawImage(bgSource, 0, 0, width, height)
            var data = ctx.getImageData(0, 0, width, height).data
            var totalPixels = data.length / 4
            var rSum = 0, gSum = 0, bSum = 0

            // 12 hue buckets for dominant accent extraction
            var bins = 12
            var binWeight = new Array(bins).fill(0)
            var binR = new Array(bins).fill(0)
            var binG = new Array(bins).fill(0)
            var binB = new Array(bins).fill(0)

            for (let i = 0; i < data.length; i += 4) {
                var pr = data[i]
                var pg = data[i + 1]
                var pb = data[i + 2]
                rSum += pr; gSum += pg; bSum += pb

                var rn = pr / 255, gn = pg / 255, bn = pb / 255
                var max = Math.max(rn, gn, bn), min = Math.min(rn, gn, bn)
                var d = max - min
                var l = (max + min) / 2
                if (d > 0.08 && l > 0.08 && l < 0.92) {
                    var s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
                    var h = 0
                    if (max === rn) h = ((gn - bn) / d + (gn < bn ? 6 : 0)) / 6
                    else if (max === gn) h = ((bn - rn) / d + 2) / 6
                    else h = ((rn - gn) / d + 4) / 6

                    var bin = Math.floor(h * bins) % bins
                    var w = s * (1 - Math.abs(2 * l - 1) * 0.6)
                    binWeight[bin] += w
                    binR[bin] += rn * w
                    binG[bin] += gn * w
                    binB[bin] += bn * w
                }
            }

            var luminance = (0.299 * (rSum / totalPixels) + 0.587 * (gSum / totalPixels) + 0.114 * (bSum / totalPixels)) / 255

            // 1. STEP ONE: CALCULATE AND ASSIGN CLOCK COLOR
            container.finalClockColor = (luminance > 0.5) ? "black" : "white"

            // 2. STEP TWO: EXTRACT DOMINANT ACCENT COLOR
            var bestBin = -1
            var bestWeight = 0
            for (let b = 0; b < bins; b++) {
                if (binWeight[b] > bestWeight) {
                    bestWeight = binWeight[b]
                    bestBin = b
                }
            }
            if (bestBin >= 0 && bestWeight > 0.2) {
                var ar = binR[bestBin] / bestWeight
                var ag = binG[bestBin] / bestWeight
                var ab = binB[bestBin] / bestWeight
                var amax = Math.max(ar, ag, ab), amin = Math.min(ar, ag, ab)
                var ad = amax - amin
                var al = (amax + amin) / 2
                var as = ad === 0 ? 0 : (al > 0.5 ? ad / (2 - amax - amin) : ad / (amax + amin))
                var ah = 0
                if (ad > 0) {
                    if (amax === ar) ah = ((ag - ab) / ad + (ag < ab ? 6 : 0)) / 6
                    else if (amax === ag) ah = ((ab - ar) / ad + 2) / 6
                    else ah = ((ar - ag) / ad + 4) / 6
                }
                var finalS = Math.min(0.85, Math.max(0.4, as))
                var finalL = Math.min(0.60, Math.max(0.44, al))
                container.accentColor = Qt.hsla(ah, finalS, finalL, 1.0)
            } else {
                container.accentColor = (luminance > 0.5) ? "#27272a" : "#71717a"
            }

            console.log("Calculated Color: " + container.finalClockColor + ", Accent: " + container.accentColor)

            // 3. STEP THREE: WAIT FOR PROPERTIES TO SETTLE BEFORE REVEAL
            revealTimer.start()
        }
    }

    Timer {
        id: revealTimer
        interval: 150
        onTriggered: container.readyToReveal = true
    }

    Rectangle {
        anchors.fill: parent; color: "black"; opacity: 0.35
    }

    // THE CLOCK
    Clock {
        id: clock
        anchors.top: parent.top; anchors.left: parent.left; anchors.margins: 80
        fontName: container.clockFont
        dateFontName: container.dateFont
        textColor: container.finalClockColor

        visible: container.readyToReveal
        opacity: visible ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation {
                duration: 600;
                easing.type: Easing.OutQuint
            }
        }
    }

    LoginPanel {
        id: loginPanel
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 72; width: 300
        fontName: container.globalFont; textColor: "white"
        accentColor: container.accentColor
        userIndex: container.userIdx; sessionIndex: container.sessionIdx
        onUserSelected: (index) => { container.userIdx = index }
    }

    Item {
        id: sessionSelector
        width: 220; height: sessionDropdown.open ? sessionDropdown.height + sessionButton.height + 10 : sessionButton.height
        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 50
        visible: sessionModel ? sessionModel.count > 1 : false

        Rectangle {
            id: sessionDropdown
            property bool open: container.sessionDropdownOpen
            width: parent.width; height: Math.min(200, (sessionModel ? sessionModel.count : 0) * 44 + 16)
            anchors.left: parent.left; anchors.bottom: sessionButton.top; anchors.bottomMargin: 10
            visible: open; z: 100
            color: Qt.rgba(0, 0, 0, 0.9); radius: Math.min(22, height / 2); border.color: Qt.rgba(255, 255, 255, 0.15)
            ListView {
                id: sessionList; anchors.fill: parent; anchors.margins: 8; model: sessionModel; clip: true; focus: sessionDropdown.open
                currentIndex: container.sessionIdx; highlightFollowsCurrentItem: true
                highlight: Item { width: sessionList.width; height: 44; Rectangle { width: 6; height: 6; radius: height / 2; color: container.accentColor; anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter } }
                Keys.onUpPressed: decrementCurrentIndex(); Keys.onDownPressed: incrementCurrentIndex()
                Keys.onReturnPressed: { container.sessionIdx = currentIndex; container.sessionDropdownOpen = false; loginPanel.focusPassword() }
                delegate: MouseArea {
                    width: sessionList.width; height: 44; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { container.sessionIdx = index; container.sessionDropdownOpen = false; loginPanel.focusPassword() }
                    onEntered: sessionList.currentIndex = index
                    Text { anchors.centerIn: parent; text: container.cleanSessionName(model.name || model.display || "SESSION").toUpperCase(); font.family: container.globalFont; font.pixelSize: 11; color: sessionList.currentIndex === index ? container.accentColor : Qt.rgba(255, 255, 255, 0.6) }
                }
            }
        }

        MouseArea {
            id: sessionButton
            width: parent.width; height: 38
            anchors.left: parent.left; anchors.bottom: parent.bottom
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: container.sessionDropdownOpen = !container.sessionDropdownOpen
            Rectangle {
                anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.55); radius: height / 2; border.color: Qt.rgba(255, 255, 255, 0.18)
                RowLayout {
                    anchors.centerIn: parent; spacing: 8
                    Text { text: container.activeSessionName().toUpperCase(); font.family: container.globalFont; font.pixelSize: 10; color: "white"; opacity: 0.75 }
                    Image {
                        Layout.preferredWidth: 12
                        Layout.preferredHeight: 12
                        source: "assets/icons/chevron-down.svg"
                        sourceSize: Qt.size(24, 24)
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                        opacity: 0.6
                        rotation: container.sessionDropdownOpen ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
    }

    Connections { target: sddm; function onLoginFailed() { loginPanel.triggerError() } }
    Timer { id: focusTimer; interval: 100; onTriggered: loginPanel.focusPassword() }

    PowerMenu {
        id: powerMenu
        anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 50
        fontName: container.globalFont; textColor: container.finalClockColor
        accentColor: container.accentColor
        visible: container.readyToReveal
        opacity: visible ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.OutQuint } }
    }

    Keys.onEscapePressed: { container.sessionDropdownOpen = false; loginPanel.closeDropdown(); loginPanel.focusPassword() }
}
