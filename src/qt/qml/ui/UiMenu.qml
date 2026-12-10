// A pop-up menu button, as the Mac's Picker(.menu): shows the chosen item, a click lists them all.
// `items` are the words; `values` (optional) what each stands for; `current` the chosen index.
import QtQuick
import QtQuick.Controls.Basic

ComboBox {
    id: c
    property string tip: ""
    property bool small: false
    implicitHeight: small ? 20 : 24
    font.pixelSize: small ? Look.small : Look.body
    focusPolicy: Qt.StrongFocus
    leftPadding: 9
    rightPadding: 22
    contentItem: Text {
        text: c.displayText
        color: Look.text
        font: c.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Text {
        x: c.width - width - 8
        anchors.verticalCenter: parent.verticalCenter
        text: "⌄"
        color: Look.secondary
        font.pixelSize: 12
    }
    background: Rectangle {
        radius: height / 2
        color: c.down ? Look.faint : Look.fill
        border.color: c.visualFocus ? Look.accent : Look.hairline
        border.width: c.visualFocus ? 2 : 1
    }
    opacity: enabled ? 1 : 0.4
    delegate: ItemDelegate {
        width: Math.max(c.width, 160)
        height: 26
        highlighted: c.highlightedIndex === index
        contentItem: Text {
            text: c.textRole ? (Array.isArray(c.model) ? modelData[c.textRole] : model[c.textRole]) : modelData
            color: highlighted ? Look.onAccent : Look.text
            font.pixelSize: Look.body
            font.weight: index === c.currentIndex ? Font.DemiBold : Font.Normal
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        background: Rectangle { radius: 5; color: highlighted ? Look.selection : "transparent" }
    }
    popup: Popup {
        y: c.height + 2
        width: Math.max(c.width, 200)
        implicitHeight: Math.min(contentItem.implicitHeight + 8, 420)
        padding: 4
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: c.popup.visible ? c.delegateModel : null
            currentIndex: c.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator {}
        }
        background: Rectangle { radius: 8; color: Look.card; border.color: Look.faint }
    }
    ToolTip.visible: tip !== "" && hovered && !popup.visible
    ToolTip.delay: 800
    ToolTip.text: tip
}
