import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects

Item {
    id: root
    width: 220
    height: 48

    property color accentColor: "#D71921" // Nothing Red
    property color textColor: "white"
    property string fontName: ""
    property string symbolFontName: ""

    RowLayout {
        id: powerRow
        spacing: 12
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        // Sleep
        Button {
            id: sleepBtn
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40

            background: Rectangle {
                color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, sleepBtn.hovered ? 0.22 : 0.12)
                radius: height / 2
            }

            contentItem: Item {
                Image {
                    id: sleepIcon
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    source: "../assets/icons/sleep.svg"
                    sourceSize: Qt.size(36, 36)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                    visible: false
                }
                MultiEffect {
                    source: sleepIcon
                    anchors.fill: sleepIcon
                    colorization: 1.0
                    colorizationColor: root.textColor
                }
            }

            onClicked: sddm.suspend()
            MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton; cursorShape: Qt.PointingHandCursor }
        }

        // Restart
        Button {
            id: restartBtn
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40

            background: Rectangle {
                color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, restartBtn.hovered ? 0.22 : 0.12)
                radius: height / 2
            }

            contentItem: Item {
                Image {
                    id: restartIcon
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    source: "../assets/icons/restart.svg"
                    sourceSize: Qt.size(36, 36)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                    visible: false
                }
                MultiEffect {
                    source: restartIcon
                    anchors.fill: restartIcon
                    colorization: 1.0
                    colorizationColor: root.textColor
                }
            }

            onClicked: sddm.reboot()
            MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton; cursorShape: Qt.PointingHandCursor }
        }

        // Power (Red Accent)
        Button {
            id: powerBtn
            Layout.preferredWidth: 44
            Layout.preferredHeight: 44

            background: Rectangle {
                color: root.accentColor
                radius: height / 2
            }

            contentItem: Item {
                Image {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    source: "../assets/icons/power.svg"
                    sourceSize: Qt.size(40, 40)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                }
            }

            onClicked: sddm.powerOff()
            MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton; cursorShape: Qt.PointingHandCursor }
        }
    }
}
