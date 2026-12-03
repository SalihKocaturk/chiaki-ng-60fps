import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

CheckBox {

    // Framelace: on/off settings read as a switch
    id: flCheck
    font.family: "Geist"
    font.pixelSize: 15
    spacing: 12
    indicator: Rectangle {
        x: flCheck.leftPadding
        y: flCheck.topPadding + (flCheck.availableHeight - height) / 2
        width: 36; height: 22; radius: 11
        opacity: flCheck.enabled ? 1 : 0.45
        color: flCheck.checked ? "#6ea8ff" : "#1a1e28"
        border.width: flCheck.visualFocus ? 2 : (flCheck.checked ? 0 : 1)
        border.color: flCheck.visualFocus ? "#eef0f5" : Qt.rgba(0.933, 0.941, 0.961, 0.16)
        Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Rectangle {
            width: 16; height: 16; radius: 8
            y: 3
            x: flCheck.checked ? 17 : 3
            color: flCheck.checked ? "#0b0d14" : "#a3a9b8"
            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }
    }
    contentItem: Text {
        leftPadding: flCheck.indicator.width + flCheck.spacing
        text: flCheck.text
        font: flCheck.font
        color: flCheck.enabled ? "#eef0f5" : "#7a8296"
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.WordWrap
    }
    background: Rectangle {
        radius: 8
        color: flCheck.hovered ? Qt.rgba(0.933, 0.941, 0.961, 0.04) : "transparent"
    }
    property bool firstInFocusChain: false
    property bool lastInFocusChain: false
    property bool sendOutput: false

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
                toggle();
                clicked();
            }
            event.accepted = true;
            break;
        }
    }
}
