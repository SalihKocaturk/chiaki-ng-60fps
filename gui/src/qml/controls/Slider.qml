import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

Slider {

    id: flSlider
    background: Rectangle {
        x: flSlider.leftPadding
        y: flSlider.topPadding + flSlider.availableHeight / 2 - height / 2
        implicitWidth: 200
        implicitHeight: 4
        width: flSlider.availableWidth
        height: 4
        radius: 2
        color: "#1a1e28"
        opacity: flSlider.enabled ? 1 : 0.45
        Rectangle {
            width: flSlider.visualPosition * parent.width
            height: parent.height
            radius: 2
            color: "#6ea8ff"
        }
    }
    handle: Rectangle {
        x: flSlider.leftPadding + flSlider.visualPosition * (flSlider.availableWidth - width)
        y: flSlider.topPadding + flSlider.availableHeight / 2 - height / 2
        implicitWidth: 18
        implicitHeight: 18
        radius: 9
        color: "#eef0f5"
        border.width: flSlider.visualFocus ? 3 : 0
        border.color: "#6ea8ff"
        scale: flSlider.pressed ? 1.15 : 1.0
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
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
        }
    }
}
