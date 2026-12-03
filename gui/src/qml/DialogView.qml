import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

Item {
    id: dialog
    property alias header: headerLabel.text
    property alias title: titleLabel.text
    property alias buttonText: okButton.text
    property alias buttonEnabled: okButton.enabled
    property alias buttonVisible: okButton.visible
    property alias backVisible: backButton.visible
    property Item restoreFocusItem
    default property Item mainItem: null

    signal accepted()
    signal rejected()

    function close() {
        root.closeDialog();
    }

    Keys.onEscapePressed: close()

    Keys.onMenuPressed: {
        if (okButton.enabled)
            okButton.clicked()
    }

    StackView.onDeactivating: {
        restoreFocusItem = Window.window.activeFocusItem;
    }

    StackView.onActivated: {
        if (!restoreFocusItem) {
            let item = mainItem.nextItemInFocusChain();
            if (item)
                item.forceActiveFocus(Qt.TabFocusReason);
        } else {
            restoreFocusItem.forceActiveFocus(Qt.TabFocusReason);
            restoreFocusItem = null;
        }
    }

    onMainItemChanged: {
        if (mainItem) {
            mainItem.parent = contentItem;
            mainItem.anchors.fill = contentItem;
        }
    }

    // Framelace header: back, title, optional action; quiet ink with a hairline
    Rectangle {
        id: toolBar
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        height: 64
        color: "#07080d"

        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 1
            color: Qt.rgba(0.933, 0.941, 0.961, 0.08)
        }

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 16
                rightMargin: 16
            }
            spacing: 12

            AbstractButton {
                id: backButton
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                focusPolicy: Qt.NoFocus
                onClicked: {
                    dialog.rejected();
                    dialog.close();
                }
                scale: pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: backButton.pressed ? 90 : 160; easing.type: Easing.OutCubic } }
                background: Rectangle {
                    radius: 10
                    color: backButton.hovered ? "#232836" : "#1a1e28"
                    border.width: 1
                    border.color: Qt.rgba(0.933, 0.941, 0.961, 0.10)
                }
                contentItem: Canvas {
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        ctx.strokeStyle = "#eef0f5";
                        ctx.lineWidth = 1.5;
                        ctx.lineCap = "round";
                        ctx.lineJoin = "round";
                        ctx.beginPath();
                        ctx.moveTo(width / 2 + 3, height / 2 - 6);
                        ctx.lineTo(width / 2 - 3, height / 2);
                        ctx.lineTo(width / 2 + 3, height / 2 + 6);
                        ctx.stroke();
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    id: titleLabel
                    font.family: "Geist"
                    font.pixelSize: 20
                    font.weight: Font.Medium
                    color: "#eef0f5"
                }
                Text {
                    id: headerLabel
                    Layout.fillWidth: true
                    visible: text !== ""
                    elide: Text.ElideRight
                    font.family: "Geist"
                    font.pixelSize: 12
                    color: "#7a8296"
                }
            }

            Button {
                id: okButton
                Layout.preferredHeight: 40
                focusPolicy: Qt.NoFocus
                onClicked: dialog.accepted()
                font.family: "Geist"
                font.pixelSize: 15
                font.weight: Font.Medium
                leftPadding: 18
                rightPadding: 18
                scale: pressed ? 0.97 : 1.0
                Behavior on scale { NumberAnimation { duration: okButton.pressed ? 90 : 160; easing.type: Easing.OutCubic } }
                background: Rectangle {
                    radius: 10
                    color: okButton.hovered ? "#ffffff" : "#eef0f5"
                    opacity: okButton.enabled ? 1 : 0.4
                }
                contentItem: Row {
                    spacing: 8
                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18; height: 18
                        sourceSize: Qt.size(18, 18)
                        source: "qrc:/icons/options.svg"
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: okButton.text
                        font: okButton.font
                        color: "#0b0d14"
                    }
                }
            }
        }
    }

    Item {
        id: contentItem
        anchors {
            top: toolBar.bottom
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
    }
}
