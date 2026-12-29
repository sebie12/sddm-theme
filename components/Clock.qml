import QtQuick

Item {
    id: root
    width: 600
    height: 300

    property string fontName: ""
    property string dateFontName: ""
    property color textColor: "transparent"
    property string symbolFontName: ""

    function getOSLogo(name) {
        var n = name.toLowerCase()
        if (n.includes("arch")) return "󰣇"
        if (n.includes("ubuntu")) return "󰕈"
        if (n.includes("fedora")) return "󰣛"
        if (n.includes("debian")) return "󰣚"
        if (n.includes("manjaro")) return "󱘊"
        if (n.includes("mint")) return "󰣭"
        if (n.includes("kali")) return "󴑗"
        if (n.includes("pop")) return "󰣏"
        if (n.includes("nix")) return "󱄅"
        if (n.includes("gentoo")) return "󰣨"
        if (n.includes("suse")) return "󰣫"
        if (n.includes("void")) return "󰣦"
        if (n.includes("artix")) return "󰣆"
        if (n.includes("alpine")) return "󰣪"
        if (n.includes("cent")) return "󰣑"
        if (n.includes("garuda")) return "󱄊"
        if (n.includes("endeavour")) return "󰣚"
        return ""
    }

    property string currentHostName: (sddm.hostName && sddm.hostName !== "") ? sddm.hostName : "archlinux"
    property string timeStr: "00:00"

    Column {
        anchors.left: parent.left
        anchors.top: parent.top
        spacing: 2

        Text {
            id: clockLabel
            text: root.timeStr
            font.family: root.fontName
            font.pixelSize: 120
            font.weight: Font.Bold
            color: root.textColor
        }

        Text {
            id: dateLabel
            anchors.left: parent.left
            anchors.leftMargin: 4
            text: Qt.formatDate(new Date(), "ddd, d MMM").toUpperCase()
            font.family: root.dateFontName || root.fontName
            font.pixelSize: 20
            font.weight: Font.Normal
            font.letterSpacing: 0.5
            color: root.textColor
            opacity: 0.9
        }
    }

    Timer {
        id: timeTimer
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var date = new Date();
            var hours = date.getHours();
            var minutes = date.getMinutes();

            if (config.use24HourClock === "true") {
                // 24-hour format
                const hStr = hours < 10 ? "0" + hours : "" + hours;
                const mStr = minutes < 10 ? "0" + minutes : "" + minutes;
                root.timeStr = hStr + ":" + mStr;
            } else {
                // 12-hour format
                hours = hours % 12;
                if (hours === 0) hours = 12;
                const hStr12 = hours < 10 ? "0" + hours : "" + hours;
                const mStr12 = minutes < 10 ? "0" + minutes : "" + minutes;
                root.timeStr = hStr12 + ":" + mStr12;
            }
        }
    }
}
