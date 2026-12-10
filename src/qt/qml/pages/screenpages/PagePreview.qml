// What the selected page looks like on the stick's screen (PagePreview).
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    spacing: 4
    UiLabel { text: "On the stick's screen"; color: Look.secondary }
    StickScreen { lines: App.pagePreview }
    UiNote {
        Layout.preferredWidth: 190
        font.pixelSize: Look.small
        text: App.pagePreviewLive ? "Numbers from X-Plane, live."
            : App.pagesOpen ? "Numbers are made up (1234.5): X-Plane is not answering. In X-Plane, Settings > Network: accept incoming connections."
            : "Numbers are made up (1234.5). Open the pages editor to see X-Plane's."
    }
}
