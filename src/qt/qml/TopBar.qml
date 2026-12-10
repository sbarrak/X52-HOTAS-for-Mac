// The bar at the top of a glass-layout window: the page's name, the profile in use, search, Demo, undo and redo,
// and the Basic / Advanced switch. So far only the profile picker works; the rest comes with the pages behind it.
import QtQuick
import QtQuick.Controls.Basic

Item {
    id: bar
    property string page: "Home"
    readonly property string shortcut: Qt.platform.os === "osx" ? "⌘K" : "Ctrl K"
    height: 52

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: bar.page
            color: Look.text
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }

        ComboBox {
            id: profiles
            width: 230; height: 24
            anchors.verticalCenter: parent.verticalCenter
            model: stick.profiles
            currentIndex: stick.profiles.indexOf(stick.profileKey)
            displayText: stick.profileTitle(stick.profileKey)
            onActivated: index => stick.selectProfile(stick.profiles[index])
            delegate: ItemDelegate {
                width: profiles.width
                text: stick.profileTitle(modelData)
                highlighted: profiles.highlightedIndex === index
            }
            contentItem: Text {
                leftPadding: 12
                text: profiles.displayText
                color: Look.text
                font.pixelSize: 13
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
            indicator: Text {
                x: profiles.width - width - 10
                anchors.verticalCenter: parent.verticalCenter
                text: "⌃\n⌄"
                lineHeight: 0.5
                color: Look.secondary
                font.pixelSize: 9
            }
            background: Rectangle { radius: 6; color: Look.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06) }
            Accessible.name: "Profile in use"
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Icon { name: "more"; size: 16 }
            Icon { name: "chevron"; size: 8; rotation: 90; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Rectangle {
            width: 220; height: 28; radius: 7
            anchors.verticalCenter: parent.verticalCenter
            color: Look.dark ? Qt.rgba(1, 1, 1, 0.08) : "white"
            border.color: Look.faint
            Row {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7
                Icon { name: "search"; size: 14; colour: Look.secondary; anchors.verticalCenter: parent.verticalCenter }
                Text { text: "/help with search"; color: Look.secondary; font.pixelSize: 13 }
            }
            Text {
                anchors.right: parent.right; anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: bar.shortcut
                color: Look.secondary
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }
        }

        Rectangle {
            width: 82; height: 24; radius: 6
            anchors.verticalCenter: parent.verticalCenter
            color: Look.dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.04)
            opacity: 0.6
            Row {
                anchors.centerIn: parent
                spacing: 6
                Icon { name: "play"; size: 11; colour: Look.secondary; anchors.verticalCenter: parent.verticalCenter }
                Text { text: "Demo"; color: Look.secondary; font.pixelSize: 13 }
            }
        }

        Rectangle {
            width: 80; height: 22; radius: 6
            anchors.verticalCenter: parent.verticalCenter
            color: Look.dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.04)
            opacity: 0.6
            Row {
                anchors.centerIn: parent
                spacing: 22
                Icon { name: "undo"; size: 13; colour: Look.secondary }
                Icon { name: "redo"; size: 13; colour: Look.secondary }
            }
        }

        Rectangle {
            width: 160; height: 28; radius: 14
            anchors.verticalCenter: parent.verticalCenter
            color: Look.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05)
            Rectangle {
                x: 2; y: 2; width: 64; height: 24; radius: 12
                color: Qt.rgba(Look.blue.r, Look.blue.g, Look.blue.b, 0.55)
                border.color: Look.blue
                border.width: 1.5
            }
            Text { x: 2; width: 64; height: 28; text: "Basic"; color: Look.text; font.pixelSize: 13; font.weight: Font.DemiBold
                   horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            Text { x: 68; width: 90; height: 28; text: "Advanced"; color: Look.text; font.pixelSize: 13
                   horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
        }
    }

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Look.hairline }
}
