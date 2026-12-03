import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

TextField {

    id: flField
    font.family: "Geist"
    font.pixelSize: 15
    color: "#eef0f5"
    placeholderTextColor: "#7a8296"
    selectionColor: "#6ea8ff"
    selectedTextColor: "#0b0d14"
    implicitHeight: 40
    leftPadding: 14
    rightPadding: 14
    topPadding: 0
    bottomPadding: 0
    verticalAlignment: TextInput.AlignVCenter
    background: Rectangle {
        implicitWidth: 200
        implicitHeight: 40
        radius: 10
        color: flField.readOnly ? "#1a1e28" : "#11141c"
        border.width: flField.visualFocus || !flField.readOnly ? 2 : 1
        border.color: flField.visualFocus || !flField.readOnly ? "#6ea8ff" : Qt.rgba(0.933, 0.941, 0.961, 0.10)
    }
    property bool firstInFocusChain: false
    property bool lastInFocusChain: false
    property bool sendOutput: false
    readOnly: true

    onActiveFocusChanged: {
        if (!activeFocus)
            readOnly = true;
    }

    Keys.onPressed: (event) => {
        switch (event.key) {
        case Qt.Key_Up:
            if (!firstInFocusChain && readOnly) {
                let item = nextItemInFocusChain(false);
                if (item)
                    item.forceActiveFocus(Qt.TabFocusReason);
                if(!sendOutput)
                    event.accepted = true;
            }
            break;
        case Qt.Key_Down:
            if (!lastInFocusChain && readOnly) {
                let item = nextItemInFocusChain();
                if (item)
                    item.forceActiveFocus(Qt.TabFocusReason);
                if(!sendOutput)
                    event.accepted = true;
            }
            break;
        case Qt.Key_Return:
            if (readOnly) {
                readOnly = false;
                Qt.inputMethod.show();
                event.accepted = true;
            } else {
                readOnly = true;
            }
            break;
        case Qt.Key_Escape:
            if (!readOnly) {
                readOnly = true;
                editingFinished();
                event.accepted = true;
            }
            break;
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: parent.readOnly
        onClicked: {
            parent.forceActiveFocus(Qt.TabFocusReason);
            parent.readOnly = false;
            Qt.inputMethod.show();
        }
    }
}
