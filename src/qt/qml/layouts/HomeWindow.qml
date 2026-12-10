// Home Base (HomeWindow in home.swift): a board of tiles with live previews; a page opens full window, with the way
// back and everything the board's top line offers. The board and the page fade into each other.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

Rectangle {
    id: window
    color: Look.ground
    clip: true
    // The Home button: a soft colour opposite the skin's on the colour wheel, so it stands out from the theme.
    readonly property color homeButton: Qt.hsva(((Look.accent.hsvHue >= 0 ? Look.accent.hsvHue : 0.6) + 0.5) % 1, 0.45, 0.96, 1)

    // The ground: the skin's colour glowing from the top left, and faintly from the bottom right.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.10) }
            GradientStop { position: 0.6; color: "transparent" }
            GradientStop { position: 1; color: Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.05) }
        }
        Accessible.ignored: true
    }

    // The keyboard goes with what is shown, so Escape reaches the page and the arrows the board.
    Connections {
        target: App
        function onOverviewChanged() { if (App.overview) board.forceActiveFocus(); else page.forceActiveFocus() }
    }
    Component.onCompleted: if (!App.overview) page.forceActiveFocus()

    HomeBoard {
        id: board
        anchors.fill: parent
        opacity: App.overview ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { enabled: !Host.reduceMotion(); NumberAnimation { duration: 220; easing.type: Easing.OutQuad } }
    }

    // ---- A page, full window
    FocusScope {
        id: page
        anchors.fill: parent
        opacity: App.overview ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { enabled: !Host.reduceMotion(); NumberAnimation { duration: 220; easing.type: Easing.OutQuad } }
        Keys.onEscapePressed: App.showOverview()
        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 24; anchors.rightMargin: 24; anchors.topMargin: 14; anchors.bottomMargin: 14
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                z: 1
                AbstractButton {
                    id: back
                    implicitHeight: 42
                    implicitWidth: backRow.implicitWidth + 27
                    focusPolicy: Qt.StrongFocus
                    onClicked: App.showOverview()
                    Accessible.name: "Home"
                    ToolTip.visible: hovered; ToolTip.delay: 800; ToolTip.text: "Back to Home (Ctrl+[ or Escape)"
                    background: Rectangle {
                        radius: height / 2
                        color: window.homeButton
                        border.color: Look.text
                        border.width: back.visualFocus ? 2 : 0
                    }
                    contentItem: Item {
                        Row {
                            id: backRow
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 5
                            Icon { name: "chevron"; size: 12; rotation: 180; colour: Qt.rgba(0, 0, 0, 0.85); anchors.verticalCenter: parent.verticalCenter }
                            Text { text: "Home"; color: Qt.rgba(0, 0, 0, 0.85); font.pixelSize: 14; font.weight: Font.DemiBold }
                        }
                    }
                }
                PageBadge { symbol: Look.pageIcon(App.tab); colour: Look.pageTint(App.tab); size: 42 }
                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Text { text: App.pageTitle(App.tab); color: Look.text; font.pixelSize: 24; font.bold: true; elide: Text.ElideRight
                           Layout.fillWidth: true; Accessible.role: Accessible.Heading }
                    Text { text: Look.pageSubtitle(App.tab); color: Look.secondary; font.pixelSize: Look.callout; elide: Text.ElideRight
                           Layout.fillWidth: true }
                }
                ProfileControls { pickerWidth: Math.max(170, Math.min(220, window.width - 900)) }
                SearchBar { Layout.preferredWidth: 200 }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                StickStatus {}
                Item { Layout.fillWidth: true }
                UndoDeleteButton {}
                DemoButton {}
                UndoRedoButtons {}
                ViewSwitch {}
            }
            StatusStrip { Layout.fillWidth: true; pluginNote: true }
            HomeGroup {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 22
                SlidingPage { Layout.fillWidth: true; Layout.fillHeight: true; key: App.tab }
            }
            XPlaneFooter { Layout.fillWidth: true; compact: true }
        }
    }
    PageKeys {}
}
