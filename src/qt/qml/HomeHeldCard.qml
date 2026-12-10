// What is held on the stick and what moved last (HeldTile in frosthome.swift). On Frost's and Military's Home.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ControlCard {
    title: "Test"; icon: Look.pageIcon(4); tinted: true; tint: Look.pageTint(4)
    note: App.connected ? "" : "No stick"
    onOpenPage: App.open(4)
    ColumnLayout {
        anchors.fill: parent
        spacing: 4
        Text { text: "Held now"; color: Look.secondary; font.pixelSize: Look.callout }
        Text { Layout.fillWidth: true; text: !App.connected || App.held === "" ? "Nothing" : App.held; color: Look.text
               font.pixelSize: 19; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
               fontSizeMode: Text.HorizontalFit; minimumPixelSize: 13 }
        Item { Layout.fillHeight: true }
        Text { Layout.fillWidth: true; text: !App.connected || App.moved === "" ? "Nothing moved yet" : "Last moved: " + App.moved
               color: Look.secondary; font.pixelSize: Look.callout; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
        Text { Layout.fillWidth: true; text: "Write on the screen, try alarms"; color: Look.secondary; font.pixelSize: Look.small
               elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9 }
    }
}
