import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

ComboBox {

    id: flCombo
    font.family: "Geist"
    font.pixelSize: 15
    implicitHeight: 40
    leftPadding: 14
    rightPadding: 36
    background: Rectangle {
        implicitWidth: 160
        implicitHeight: 40
        radius: 10
        opacity: flCombo.enabled ? 1 : 0.45
        color: flCombo.hovered || flCombo.popup.visible ? "#232836" : "#1a1e28"
        border.width: flCombo.visualFocus || flCombo.popup.visible ? 2 : 1
        border.color: flCombo.visualFocus || flCombo.popup.visible ? "#6ea8ff" : Qt.rgba(0.933, 0.941, 0.961, 0.10)
        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
    contentItem: Text {
        text: flCombo.displayText
        font: flCombo.font
        color: "#eef0f5"
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Canvas {
        x: flCombo.width - width - 14
        y: (flCombo.height - height) / 2
        width: 10; height: 6
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.strokeStyle = "#a3a9b8";
            ctx.lineWidth = 1.5;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            ctx.beginPath();
            ctx.moveTo(1, 1); ctx.lineTo(5, 5); ctx.lineTo(9, 1);
            ctx.stroke();
        }
    }
    delegate: ItemDelegate {
        id: flComboItem
        required property var model
        required property int index
        width: ListView.view ? ListView.view.width : implicitWidth
        height: 36
        highlighted: flCombo.highlightedIndex === index
        contentItem: Text {
            text: flComboItem.model[flCombo.textRole] !== undefined ? flComboItem.model[flCombo.textRole] : flComboItem.model.modelData
            font.family: "Geist"
            font.pixelSize: 15
            color: flCombo.currentIndex === flComboItem.index ? "#6ea8ff" : "#eef0f5"
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        background: Rectangle {
            radius: 6
            color: flComboItem.highlighted || flComboItem.hovered ? "#232836" : "transparent"
        }
    }
    popup.background: Rectangle {
        radius: 12
        color: "#11141c"
        border.width: 1
        border.color: Qt.rgba(0.933, 0.941, 0.961, 0.10)
    }
    property bool firstInFocusChain: false
    property bool lastInFocusChain: false
    implicitContentWidthPolicy: ComboBox.WidestText

    Keys.onPressed: (event) => {
        switch (event.key) {
        case Qt.Key_Up:
            if (!popup.visible) {
                let item = nextItemInFocusChain(false);
                if (!firstInFocusChain && item)
                    item.forceActiveFocus(Qt.TabFocusReason);
                event.accepted = true;
            }
            break;
        case Qt.Key_Down:
            if (!popup.visible) {
                let item = nextItemInFocusChain();
                if (!lastInFocusChain && item)
                    item.forceActiveFocus(Qt.TabFocusReason);
                event.accepted = true;
            }
            break;
        case Qt.Key_Return:
            if (popup.visible) {
                activated(highlightedIndex);
                popup.close();
            } else {
                popup.open();
            }
            event.accepted = true;
            break;
        }
    }

    Keys.onReleased: (event) => {
        if (event.key == Qt.Key_Return)
            event.accepted = true;
    }
}
