import QtQuick 2.15
import QtQuick.Layouts 1.15
import QtQuick.Controls 2.15

Item {
    id: root
    width: 400
    height: 350

    property color accentColor: "#D71921"
    property color textColor: "white"
    property string fontName: "serif" 
    property bool isLoggingIn: false
    
    // API for parent Main.qml
    property int userIndex: 0
    property int sessionIndex: 0
    signal userSelected(int index)

    // REACTIVE NAME BINDINGS
    property string activeUserName: {
        try {
            if (userModel && userModel.count > 0) {
                var idx = userModel.index(root.userIndex, 0)
                var n = userModel.data(idx, Qt.UserRole + 1) || userModel.data(idx, Qt.DisplayRole)
                if (n) return n
            }
        } catch(e) {}
        return sddm.lastUser ? sddm.lastUser : "USER"
    }
    
    function focusPassword() { passwordField.forceActiveFocus() }
    function reset() {
        passwordField.text = ""
        isLoggingIn = false
        userDropdown.open = false
        errorShake.stop()
        card.x = (root.width - card.width) / 2
    }

    function triggerError() { isLoggingIn = false; errorShake.start() }

    SequentialAnimation {
        id: errorShake
        property int duration: 40; property int distance: 8
        NumberAnimation { target: card; property: "x"; to: card.x - errorShake.distance; duration: errorShake.duration; easing.type: Easing.OutCubic }
        NumberAnimation { target: card; property: "x"; to: card.x + errorShake.distance; duration: errorShake.duration; easing.type: Easing.OutCubic }
        NumberAnimation { target: card; property: "x"; to: card.x - errorShake.distance; duration: errorShake.duration; easing.type: Easing.OutCubic }
        NumberAnimation { target: card; property: "x"; to: card.x + errorShake.distance; duration: errorShake.duration; easing.type: Easing.OutCubic }
        NumberAnimation { target: card; property: "x"; to: (root.width - card.width) / 2; duration: errorShake.duration; easing.type: Easing.OutCubic }
        onStarted: { card.border.color = root.accentColor; errorTimer.start() }
    }

    Timer { id: errorTimer; interval: 1000; onTriggered: card.border.color = Qt.rgba(255, 255, 255, 0.3) }

    function handleLogin() {
        if (passwordField.text === "" || isLoggingIn) { triggerError(); return }
        root.isLoggingIn = true
        sddm.login(root.activeUserName, passwordField.text, root.sessionIndex)
        loginTimeout.start()
    }

    Timer { id: loginTimeout; interval: 5000; onTriggered: root.isLoggingIn = false }

    Rectangle {
        id: card
        width: 380; height: 330
        x: (root.width - width) / 2; y: (root.height - height) / 2
        color: "transparent"; radius: 32; border.color: "transparent"; border.width: 0

        ColumnLayout {
            anchors.centerIn: parent; spacing: 20

            MouseArea {
                Layout.preferredWidth: 320; Layout.preferredHeight: 165
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: userDropdown.open = !userDropdown.open
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 10
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 128; height: 128; radius: 64
                        color: Qt.rgba(255, 255, 255, 0.08)
                        border.color: Qt.rgba(255, 255, 255, 0.25); border.width: 1.5
                        
                        Text { 
                            anchors.centerIn: parent; anchors.verticalCenterOffset: 3
                            text: root.activeUserName.charAt(0).toUpperCase()
                            color: root.textColor; font.pixelSize: 48; font.family: root.fontName 
                        }

                        // Universal Circle Avatar (Works on Qt5 & Qt6 without plugins)
                        Canvas {
                            id: avatarCanvas
                            anchors.fill: parent
                            visible: avatarImage.status === Image.Ready
                            
                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.reset();
                                // Create circular path
                                ctx.beginPath();
                                ctx.arc(width/2, height/2, width/2, 0, 2 * Math.PI);
                                ctx.closePath();
                                ctx.clip(); // Clip to circle
                                // Draw the image
                                ctx.drawImage(avatarImage, 0, 0, width, height);
                            }

                            Image {
                                id: avatarImage
                                source: "../assets/images/avatar.jpg"
                                visible: false
                                onStatusChanged: if (status === Image.Ready) avatarCanvas.requestPaint()
                            }
                        }
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter; spacing: 8
                        Text { text: root.activeUserName.toUpperCase(); color: root.textColor; font.pixelSize: 22; font.family: root.fontName }
                        Text { text: "▾"; color: root.textColor; font.pixelSize: 14; opacity: 0.5 }
                    }
                }
            }

            RowLayout {
                Layout.preferredWidth: 340; Layout.alignment: Qt.AlignHCenter; spacing: 12
                Item {
                    Layout.fillWidth: true; Layout.preferredHeight: 50
                    TextField {
                        id: passwordField; anchors.fill: parent; echoMode: TextInput.Password; color: root.textColor
                        font.pixelSize: 18; font.family: root.fontName; horizontalAlignment: TextInput.AlignHCenter
                        selectionColor: root.accentColor; enabled: !root.isLoggingIn
                        background: Rectangle { color: Qt.rgba(255, 255, 255, 0.05); radius: 14; border.color: passwordField.activeFocus ? root.accentColor : Qt.rgba(255, 255, 255, 0.2); border.width: 1 }
                        onAccepted: root.handleLogin()
                    }
                    Text { text: "ENTER PASSWORD"; font.family: root.fontName; font.pixelSize: 16; color: Qt.rgba(255, 255, 255, 0.5); anchors.centerIn: parent; visible: passwordField.text === "" && !passwordField.activeFocus; z: 5 }
                }
                Button {
                    id: loginButton; Layout.preferredWidth: 50; Layout.preferredHeight: 50; enabled: !root.isLoggingIn
                    background: Rectangle { color: root.isLoggingIn ? Qt.rgba(255, 255, 255, 0.1) : root.accentColor; radius: 25; scale: loginButton.pressed ? 0.9 : 1.0 }
                    contentItem: Item { Text { anchors.centerIn: parent; text: root.isLoggingIn ? "⋯" : "→"; color: "white"; font.pixelSize: 28 } }
                    onClicked: root.handleLogin()
                    MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton; cursorShape: Qt.PointingHandCursor }
                }
            }
        }

        // DROPDOWNS
        Rectangle {
            id: userDropdown; property bool open: false; visible: open; z: 100; width: parent.width - 20; height: Math.min(200, (userModel ? userModel.count : 0) * 50 + 20)
            anchors.top: parent.top; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            color: Qt.rgba(0, 0, 0, 0.96); radius: 24; border.color: Qt.rgba(255, 255, 255, 0.15)
            ListView {
                id: userList; anchors.fill: parent; anchors.margins: 10; model: userModel; clip: true; focus: userDropdown.open
                currentIndex: root.userIndex; highlightFollowsCurrentItem: true
                highlight: Item { width: userList.width; height: 50; Rectangle { width: 6; height: 6; radius: 3; color: root.accentColor; anchors.left: parent.left; anchors.leftMargin: 15; anchors.verticalCenter: parent.verticalCenter } }
                Keys.onUpPressed: decrementCurrentIndex(); Keys.onDownPressed: incrementCurrentIndex()
                Keys.onReturnPressed: { root.userSelected(currentIndex); userDropdown.open = false; root.focusPassword() }
                delegate: MouseArea {
                    width: userList.width; height: 50; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { root.userSelected(index); userDropdown.open = false; root.focusPassword() }
                    onEntered: userList.currentIndex = index
                    Text { anchors.centerIn: parent; text: (model.name || model.display || "USER").toUpperCase(); font.family: root.fontName; font.pixelSize: 16; color: userList.currentIndex === index ? root.accentColor : Qt.rgba(255, 255, 255, 0.6) }
                }
            }
        }

        Text {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 15; anchors.horizontalCenter: parent.horizontalCenter
            text: "NUM LOCK IS ON"; font.family: root.fontName; font.pixelSize: 10; font.letterSpacing: 1
            color: root.accentColor; opacity: 0.8; visible: keyboard.numLock
        }

    }
}
