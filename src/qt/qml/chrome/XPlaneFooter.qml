// X-Plane: the plugin's state, the messages, the folders and the guides (XPlaneFooter in chrome.swift).
// `stacked`: one thing under the other, for a narrow column. `line`: one line with the folder paths, across a wide window.
// `compact`: one line without the folder paths, which are in the tips.
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: footer
    property bool stacked: false
    property bool line: false
    property bool compact: false
    readonly property bool showFolders: App.advanced || App.xplane === "" || X52.catalog_size(0) === 0
    readonly property string stateText: App.pluginState === 2 ? "Plugin installed" : App.pluginState === 1 ? "Plugin out of date" : "Plugin not installed"
    spacing: stacked ? 6 : 12
    RowLayout {
        visible: !footer.line && !footer.compact
        spacing: 8
        UiNote {
            visible: App.xplane === ""
            Layout.fillWidth: true
            text: "X-Plane 12 was not found. Choose its folder to install the plugin."
            color: Look.orange
        }
        UiNote {
            visible: App.xplane !== "" && footer.showFolders && !footer.stacked
            text: "X-Plane: " + App.xplane
            elide: Text.ElideLeft
            wrapMode: Text.NoWrap
            Layout.maximumWidth: 360
        }
        UiNote {
            visible: App.xplane !== ""
            text: footer.stateText
            color: App.pluginState === 2 ? Look.green : Look.orange
            wrapMode: Text.NoWrap
        }
        UiButton {
            visible: App.xplane !== "" && App.pluginState !== 2
            small: true
            text: App.pluginState === 1 ? "Update plugin" : "Install plugin"
            onClicked: App.installPlugin()
        }
        Item { Layout.fillWidth: true; visible: App.xplane !== "" }
    }
    UiNote {
        visible: footer.stacked && footer.showFolders && App.xplane !== "" && !footer.line && !footer.compact
        text: "X-Plane: " + App.xplane
        elide: Text.ElideLeft
        wrapMode: Text.NoWrap
        Layout.fillWidth: true
    }
    UiNote {
        visible: App.pluginMessage !== "" && !footer.line && !footer.compact
        text: App.pluginMessage
        Layout.fillWidth: true
    }
    RowLayout {
        visible: !footer.line && !footer.compact
        spacing: 8
        UiNote {
            visible: footer.showFolders && !footer.stacked
            text: App.folder
            elide: Text.ElideLeft
            wrapMode: Text.NoWrap
            Layout.fillWidth: true
        }
        Item { Layout.fillWidth: true; visible: !footer.showFolders && !footer.stacked }
        UiButton { small: true; text: "Open guides"; onClicked: App.openGuides()
                   tip: "The folder with the manual and the button maps (Documents/X52 Pro)" }
        UiButton { small: true; visible: footer.showFolders; text: "X-Plane folder..."; onClicked: App.chooseXPlaneFolder()
                   tip: "Profiles are saved in " + App.folder }
        Item { Layout.fillWidth: true; visible: footer.stacked }
    }
    // ---- One line
    RowLayout {
        visible: footer.line || footer.compact
        Layout.fillWidth: true
        spacing: footer.compact ? 8 : 10
        UiNote {
            visible: footer.line && footer.showFolders && App.xplane !== ""
            text: "X-Plane: " + App.xplane
            elide: Text.ElideLeft
            wrapMode: Text.NoWrap
            Layout.fillWidth: true
            Layout.maximumWidth: implicitWidth
            Layout.minimumWidth: 60
        }
        UiNote {
            text: App.xplane === "" ? (footer.compact ? "X-Plane 12 was not found" : "X-Plane 12 was not found. Choose its folder to install the plugin.") : footer.stateText
            color: App.xplane !== "" && App.pluginState === 2 ? Look.green : Look.orange
            wrapMode: Text.NoWrap
        }
        UiButton {
            visible: App.xplane !== "" && App.pluginState !== 2
            small: true
            text: App.pluginState === 1 ? "Update plugin" : "Install plugin"
            onClicked: App.installPlugin()
        }
        UiNote {
            visible: App.pluginMessage !== ""
            text: App.pluginMessage
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
            Layout.fillWidth: true
            Layout.maximumWidth: implicitWidth
            Layout.minimumWidth: 60
        }
        UiNote {
            visible: footer.line && footer.showFolders
            text: App.folder
            elide: Text.ElideLeft
            wrapMode: Text.NoWrap
            Layout.fillWidth: true
            Layout.maximumWidth: implicitWidth
            Layout.minimumWidth: 60
        }
        Item { Layout.fillWidth: true; Layout.minimumWidth: 8 }
        UiButton { small: true; text: "Open guides"; onClicked: App.openGuides()
                   tip: "The folder with the manual and the button maps (Documents/X52 Pro)" }
        UiButton { small: true; visible: footer.showFolders; text: "X-Plane folder..."; onClicked: App.chooseXPlaneFolder()
                   tip: "Profiles are saved in " + App.folder }
    }
}
