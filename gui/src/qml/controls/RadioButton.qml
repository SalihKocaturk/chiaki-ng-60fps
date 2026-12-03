import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

RadioButton {

    id: flRadio
    font.family: "Geist"
    font.pixelSize: 15
    spacing: 10
    indicator: Rectangle {
        x: flRadio.leftPadding
        y: flRadio.topPadding + (flRadio.availableHeight - height) / 2
        width: 20; height: 20; radius: 10
        color: "#1a1e28"
        border.width: flRadio.visualFocus ? 2 : 1.5
        border.color: flRadio.checked || flRadio.visualFocus ? "#6ea8ff" : Qt.rgba(0.933, 0.941, 0.961, 0.22)
        Rectangle {
            anchors.centerIn: parent
            width: 10; height: 10; radius: 5
            color: "#6ea8ff"
            scale: flRadio.checked ? 1 : 0
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        }
    }
    contentItem: Text {
        leftPadding: flRadio.indicator.width + flRadio.spacing
        text: flRadio.text
        font: flRadio.font
        color: "#eef0f5"
        verticalAlignment: Text.AlignVCenter
    }
    property bool firstInFocusChain: false
    property bool lastInFocusChain: false

    Keys.onPressed: (event) => {
        switch (event.key) {
        case Qt.Key_Up:
            if (!firstInFocusChain) {
                let item = nextItemInFocusChain(false);
                if (item)
                    item.forceActiveFocus(Qt.TabFocusReason);
                event.accepted = true;
            }
            break;
        case Qt.Key_Down:
            if (!lastInFocusChain) {
                let item = nextItemInFocusChain();
                if (item)
                    item.forceActiveFocus(Qt.TabFocusReason);
                event.accepted = true;
            }
            break;
        case Qt.Key_Return:
            if (visualFocus) {
                toggle();
                toggled();
            }
            event.accepted = true;
            break;
        }
    }
}
