import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

Button {

    // Framelace: secondary button on ink, cobalt edge when focused from a controller
    id: flButton
    font.family: "Geist"
    font.pixelSize: 15
    font.weight: Font.Medium
    implicitHeight: 40
    leftPadding: 16
    rightPadding: 16
    topPadding: 0
    bottomPadding: 0
    scale: pressed ? 0.97 : 1.0
    Behavior on scale { NumberAnimation { duration: flButton.pressed ? 90 : 160; easing.type: Easing.OutCubic } }
    background: Rectangle {
        implicitWidth: 64
        implicitHeight: 40
        radius: 10
        opacity: flButton.enabled ? 1 : 0.45
        color: flButton.highlighted ? "#eef0f5" : (flButton.hovered ? "#232836" : "#1a1e28")
        border.width: flButton.visualFocus ? 2 : 1
        border.color: flButton.visualFocus ? "#6ea8ff" : Qt.rgba(0.933, 0.941, 0.961, 0.10)
        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
    contentItem: Text {
        text: flButton.text
        font: flButton.font
        color: flButton.highlighted ? "#0b0d14" : "#eef0f5"
        opacity: flButton.enabled ? 1 : 0.45
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    property bool firstInFocusChain: false
    property bool lastInFocusChain: false
    property bool sendOutput: false


    Component.onDestruction: {
        if (visualFocus) {
            let item = nextItemInFocusChain();
            if (item)
                item.forceActiveFocus(Qt.TabFocusReason);
        }
    }

    Keys.onPressed: (event) => {
        switch (event.key) {
        case Qt.Key_Up:
            if (!firstInFocusChain) {
                let item = nextItemInFocusChain(false);
                if (item)
                    item.forceActiveFocus(Qt.TabFocusReason);
                if(!sendOutput)
                    event.accepted = true;
            }
            break;
        case Qt.Key_Down:
            if (!lastInFocusChain) {
                let item = nextItemInFocusChain();
                if (item)
                    item.forceActiveFocus(Qt.TabFocusReason);
                if(!sendOutput)
                    event.accepted = true;
            }
            break;
        case Qt.Key_Return:
            if (visualFocus) {
                clicked();
            }
            event.accepted = true;
            break;
        }
    }
}
