import QtQuick 2.14
import "Icons.js" as Icons

// Line icon from the bundled Tabler Icons font; color follows the theme like text
Text {
    property string name: ""
    property int size: 20
    font.family: iconfont.name
    font.pixelSize: size
    text: Icons.cp[name] !== undefined ? Icons.cp[name] : ""
    color: theme.textColor
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    renderType: Text.QtRendering
}
