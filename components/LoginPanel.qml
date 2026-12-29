import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Item {
    id: root
    width: 300
    height: 240

    property color accentColor: "#D71921"
    property color textColor: "white"
    property string fontName: ""
    property bool isLoggingIn: false
    
    // API for parent Main.qml
    property int userIndex: 0
    property int sessionIndex: 0
    signal userSelected(int index)

    // REACTIVE NAME BINDINGS
    property string activeUserName: {
        try {
            if (userModel && userModel.count > 0) {
                const idx = userModel.index(root.userIndex, 0)
                const n = userModel.data(idx, Qt.UserRole + 1) || userModel.data(idx, Qt.DisplayRole)
                if (n) return n
            }
        } catch(e) {}
        return sddm.lastUser ? sddm.lastUser : "USER"
    }
    
    function focusPassword() { passwordField.forceActiveFocus() }
    function closeDropdown() { userDropdown.open = false }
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
        width: 280
        height: mainColumn.height + 28
        x: (root.width - width) / 2
        anchors.bottom: parent.bottom
        color: "transparent"; radius: 24; border.color: "transparent"; border.width: 0

        Column {
            id: mainColumn
            width: parent.width
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 24
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 0

            // Avatar + Username pill (pushed up when userDropdown expands)
            MouseArea {
                width: 236
                height: 98
                anchors.horizontalCenter: parent.horizontalCenter
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: userDropdown.open = !userDropdown.open
                Column {
                    anchors.centerIn: parent
                    spacing: 8
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 64; height: 64; radius: height / 2
                        color: Qt.rgba(255, 255, 255, 0.08)
                        border.color: Qt.rgba(255, 255, 255, 0.25); border.width: 1.5
                        
                        Text { 
                            anchors.centerIn: parent
                            text: root.activeUserName.charAt(0).toUpperCase()
                            color: root.textColor; font.pixelSize: 22; font.family: root.fontName; font.weight: Font.Medium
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
                    Item {
                        width: 236
                        height: 26
                        anchors.horizontalCenter: parent.horizontalCenter
                        Rectangle {
                            id: userNamePill
                            height: 26
                            width: userNameText.implicitWidth + 48
                            anchors.centerIn: parent
                            radius: height / 2
                            color: "#1a1a1a"
                            border.color: userDropdown.open ? root.accentColor : Qt.rgba(255, 255, 255, 0.15)
                            border.width: 1
                            Behavior on border.color { ColorAnimation { duration: 200 } }
                            Text {
                                id: userNameText
                                anchors.centerIn: parent
                                text: root.activeUserName.toUpperCase()
                                color: root.textColor
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                font.family: root.fontName
                            }
                            Image {
                                width: 10
                                height: 10
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                source: "../assets/icons/chevron-down.svg"
                                sourceSize: Qt.size(20, 20)
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                                opacity: 0.7
                                rotation: userDropdown.open ? 180 : 0
                                Behavior on rotation { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                            }
                        }
                    }
                }
            }

            // Spacer between avatar/name and dropdown
            Item { width: 1; height: 10 }

            // Expandable User Dropdown wrapper (expands downward, pushing name & avatar up)
            Item {
                id: dropdownWrapper
                width: 236
                height: userDropdown.open ? userDropdown.targetHeight + 10 : 0
                anchors.horizontalCenter: parent.horizontalCenter
                clip: true

                Behavior on height {
                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    id: userDropdown
                    property bool open: false
                    property real targetHeight: Math.min(150, Math.max(34, (userModel ? userModel.count : 1) * 34) + 12)
                    width: parent.width
                    height: targetHeight
                    anchors.top: parent.top
                    opacity: dropdownWrapper.height > 1 ? Math.min(1.0, dropdownWrapper.height / targetHeight) : 0.0
                    color: "#1a1a1a"
                    radius: Math.min(18, targetHeight / 2)
                    border.color: Qt.rgba(255, 255, 255, 0.15)
                    border.width: 1

                    ListView {
                        id: userList
                        anchors.fill: parent
                        anchors.margins: 6
                        model: userModel
                        clip: true
                        focus: userDropdown.open
                        currentIndex: root.userIndex
                        highlightFollowsCurrentItem: true
                        highlight: Item {
                            width: userList.width
                            height: 34
                            Rectangle {
                                width: 6
                                height: 6
                                radius: height / 2
                                color: root.accentColor
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        Keys.onUpPressed: decrementCurrentIndex()
                        Keys.onDownPressed: incrementCurrentIndex()
                        Keys.onReturnPressed: { root.userSelected(currentIndex); userDropdown.open = false; root.focusPassword() }
                        delegate: MouseArea {
                            width: userList.width
                            height: 34
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.userSelected(index); userDropdown.open = false; root.focusPassword() }
                            onEntered: userList.currentIndex = index
                            Text {
                                anchors.centerIn: parent
                                text: (model.name || model.display || "USER").toUpperCase()
                                font.family: root.fontName
                                font.pixelSize: 11
                                color: userList.currentIndex === index ? root.accentColor : Qt.rgba(255, 255, 255, 0.65)
                            }
                        }
                    }
                }
            }

            // Password field with integrated enter button (stays anchored in place)
            Item {
                width: 236
                height: 36
                anchors.horizontalCenter: parent.horizontalCenter
                TextField {
                    id: passwordField
                    anchors.fill: parent
                    echoMode: TextInput.Password
                    color: root.textColor
                    font.pixelSize: 12
                    font.family: root.fontName
                    horizontalAlignment: TextInput.AlignHCenter
                    verticalAlignment: TextInput.AlignVCenter
                    leftPadding: 36
                    rightPadding: 36
                    topPadding: 0
                    bottomPadding: 0
                    selectionColor: root.accentColor
                    enabled: !root.isLoggingIn
                    background: Rectangle {
                        color: "#1a1a1a"
                        radius: height / 2
                        border.color: passwordField.activeFocus ? root.accentColor : Qt.rgba(255, 255, 255, 0.2)
                        border.width: 1
                    }
                    onAccepted: root.handleLogin()
                }
                Text {
                    text: "ENTER PASSWORD"
                    font.family: root.fontName
                    font.pixelSize: 10
                    color: Qt.rgba(255, 255, 255, 0.5)
                    anchors.centerIn: parent
                    visible: passwordField.text === "" && !passwordField.activeFocus
                    z: 5
                }
                Button {
                    id: loginButton
                    width: 28
                    height: 28
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    z: 6
                    enabled: !root.isLoggingIn
                    background: Rectangle {
                        color: root.isLoggingIn ? Qt.rgba(255, 255, 255, 0.1) : root.accentColor
                        radius: height / 2
                        scale: loginButton.pressed ? 0.9 : 1.0
                    }
                    contentItem: Item {
                        Image {
                            anchors.centerIn: parent
                            width: 14
                            height: 14
                            source: root.isLoggingIn ? "../assets/icons/loading.svg" : "../assets/icons/arrow-right.svg"
                            sourceSize: Qt.size(28, 28)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            mipmap: true
                        }
                    }
                    onClicked: root.handleLogin()
                    MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton; cursorShape: Qt.PointingHandCursor }
                }
            }
        }

        Text {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
            text: "NUM LOCK IS ON"; font.family: root.fontName; font.pixelSize: 9; font.letterSpacing: 1
            color: root.accentColor; opacity: 0.8; visible: keyboard.numLock
        }

    }
}
