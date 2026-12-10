// A line of explanation under a control: smaller and quieter (the Mac's .callout / .caption in secondary).
import QtQuick

Text {
    property bool small: false
    color: Look.secondary
    font.pixelSize: small ? Look.small : Look.callout
    wrapMode: Text.Wrap
    textFormat: Text.PlainText
}
