// A menu that opens from a button (the Mac's Menu).
import QtQuick
import QtQuick.Controls.Basic

Menu {
    id: m
    padding: 5
    implicitWidth: 260
    background: Rectangle { implicitWidth: 260; radius: 8; color: Look.card; border.color: Look.faint }
    delegate: UiMenuItem {}
}
