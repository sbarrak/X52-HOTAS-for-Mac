// The app's window in the Crystal skin: the top bar, the page, and the dock below. Where Windows draws its glass
// behind the window (systemGlass, set from C++), the window itself stays clear; otherwise it paints a soft backdrop.
import QtQuick
import QtQuick.Window

Window {
    id: window
    property bool systemGlass: false
    width: 1120
    height: 752
    minimumWidth: 900
    minimumHeight: 620
    visible: true
    title: "X52 Pro " + stick.version + " · Crystal"
    color: systemGlass ? "transparent" : Look.windowTop

    Rectangle {
        anchors.fill: parent
        visible: !window.systemGlass
        gradient: Gradient {
            GradientStop { position: 0; color: Look.windowTop }
            GradientStop { position: 1; color: Look.windowBottom }
        }
    }

    TopBar { id: top; width: parent.width }

    CrystalHome {
        anchors { left: parent.left; right: parent.right; top: top.bottom; bottom: dock.top; topMargin: 8; bottomMargin: 4 }
        onOpenPage: page => notice.show()
    }

    Dock {
        id: dock
        width: parent.width
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        onOpenPage: page => notice.show()
    }

    // Until the other pages are built, a click on one says so for a moment.
    Rectangle {
        id: notice
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: dock.top
        anchors.bottomMargin: 8
        width: noticeText.implicitWidth + 28
        height: 30
        radius: 15
        color: Look.dark ? "#3a3a40" : "#2c2c2e"
        opacity: 0
        Text {
            id: noticeText
            anchors.centerIn: parent
            text: "Only Home is built so far in the Windows app"
            color: "white"
            font.pixelSize: 12
        }
        function show() { fade.restart() }
        SequentialAnimation {
            id: fade
            NumberAnimation { target: notice; property: "opacity"; to: 1; duration: 150 }
            PauseAnimation { duration: 1800 }
            NumberAnimation { target: notice; property: "opacity"; to: 0; duration: 300 }
        }
    }
}
