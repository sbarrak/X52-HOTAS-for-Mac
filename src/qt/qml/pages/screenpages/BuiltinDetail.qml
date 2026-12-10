// A built-in page chosen in the list. Its layout and tuning are fixed; the left wheel can skip it or meet it elsewhere.
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: bd
    property string token
    readonly property var entry: (App.revision, PageLists.wheelRows().find(r => r.token === token))
    spacing: 10
    Text { text: bd.entry ? bd.entry.title : bd.token; color: Look.text; font.pixelSize: 17 }
    UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Look.secondary
              text: "A built-in page: what it shows and how the right wheel tunes it are fixed. Here you choose whether the left wheel stops on it, and where (the arrows under the list)." }
    UiCheck { text: "The left wheel shows this page"; checked: !(bd.entry && bd.entry.hidden)
              onToggled: { X52.wheel_hide(bd.token, checked ? 0 : 1); App.tick() } }
}
