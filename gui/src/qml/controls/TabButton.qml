import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

// Framelace settings tab: quiet text, the current one is primary with a cobalt underline.
TabButton {
    id: flTab
    font.family: "Geist"
    font.pixelSize: 15
    font.weight: checked ? Font.Medium : Font.Normal
    implicitHeight: 48
    leftPadding: 16
    rightPadding: 16
    contentItem: Text {
        text: flTab.text
        font: flTab.font
        color: flTab.checked ? "#eef0f5" : (flTab.hovered ? "#c9cdd8" : "#7a8296")
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
    background: Item {
        implicitHeight: 48
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 12; rightMargin: 12 }
            height: 2
            radius: 1
            color: "#6ea8ff"
            opacity: flTab.checked ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        }
    }
}
