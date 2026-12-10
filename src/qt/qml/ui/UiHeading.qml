// A heading inside a page (the Mac's .headline).
import QtQuick

Text {
    color: Look.text
    font.pixelSize: Look.body
    font.weight: Font.DemiBold
    Accessible.role: Accessible.Heading
}
