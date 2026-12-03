import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import org.streetpea.chiaking

// Framelace shell sidebar. It stays on screen while the right side changes
// (consoles, settings and its sections, dialogs), and hides during a stream.
Rectangle {
    id: sidebar
    property StackView stackView
    readonly property Item page: stackView ? stackView.currentItem : null
    readonly property bool inSettings: page !== null && page.isSettings === true
    readonly property bool atHome: stackView !== null && stackView.depth <= 1

    readonly property color inkCard: "#11141c"
    readonly property color inkRaised: "#1a1e28"
    readonly property color textPrimary: "#eef0f5"
    readonly property color textSecondary: "#a3a9b8"
    readonly property color textMuted: "#7a8296"
    readonly property color accent: "#6ea8ff"
    readonly property color hairline: Qt.rgba(238 / 255, 240 / 255, 245 / 255, 0.08)

    // tab: settings tab index; part: a named place inside that tab (see SettingsDialog.revealSection)
    readonly property var sections: [
        { name: qsTr("General"), tab: 0, part: "" },
        { name: qsTr("Video"), tab: 1, part: "" },
        { name: qsTr("Frame generation"), tab: 1, part: "framegen" },
        { name: qsTr("Stream"), tab: 2, part: "" },
        { name: qsTr("Audio and Wi-Fi"), tab: 3, part: "" },
        { name: qsTr("Consoles"), tab: 4, part: "" },
        { name: qsTr("Keys"), tab: 5, part: "" },
        { name: qsTr("Controllers"), tab: 6, part: "" },
        { name: qsTr("Remote"), tab: 7, part: "" },
        { name: qsTr("Profiles and backup"), tab: 8, part: "" }
    ]
    property string lastPart: ""
    // Leaving the Video tab (L1/R1 or a click) clears the frame generation mark
    Connections {
        target: sidebar.inSettings ? sidebar.page : null
        ignoreUnknownSignals: true
        function onCurrentTabChanged() {
            if (sidebar.page && sidebar.page.currentTab !== 1)
                sidebar.lastPart = "";
        }
    }

    function openSettings(section, part) {
        lastPart = part || "";
        if (part) {
            root.showSettingsDialog(part);
            return;
        }
        if (!inSettings) {
            if (stackView.depth > 1)
                stackView.pop(stackView.get(0), StackView.Immediate);
            root.showSettingsDialog();
        }
        if (section !== undefined && stackView.currentItem && stackView.currentItem.isSettings)
            stackView.currentItem.currentTab = section;
    }

    width: 248
    color: "#07080d"

    Rectangle {
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        width: 1
        color: sidebar.hairline
    }

    component NavRow: AbstractButton {
        id: nav
        property string iconName: ""
        property bool current: false
        property bool sub: false
        property bool deep: false
        focusPolicy: Qt.NoFocus
        implicitHeight: sub ? 32 : 36
        Layout.fillWidth: true
        scale: pressed ? 0.98 : 1.0
        Behavior on scale { NumberAnimation { duration: nav.pressed ? 90 : 160; easing.type: Easing.OutCubic } }
        background: Rectangle {
            radius: 8
            color: nav.current ? sidebar.inkRaised : (nav.hovered ? sidebar.inkCard : "transparent")
            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Rectangle {
                visible: nav.current
                anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 6; rightMargin: 6 }
                height: 1
                color: Qt.rgba(1, 1, 1, 0.06)
            }
        }
        contentItem: Row {
            leftPadding: nav.deep ? 52 : (nav.sub ? 36 : 10)
            spacing: 10
            Image {
                visible: nav.iconName !== ""
                anchors.verticalCenter: parent.verticalCenter
                width: 16; height: 16
                sourceSize: Qt.size(16, 16)
                source: nav.iconName === "" ? "" : "qrc:/icons/fl-" + nav.iconName + (nav.current ? "-on" : "") + ".svg"
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: nav.text
                font.family: "Geist"
                font.pixelSize: nav.sub ? 13 : 14
                color: nav.current ? sidebar.textPrimary : sidebar.textSecondary
            }
        }
    }

    component Keycap: Rectangle {
        property alias label: capText.text
        implicitWidth: capText.implicitWidth + 12
        implicitHeight: 20
        radius: 5
        color: sidebar.inkRaised
        border.width: 1
        border.color: sidebar.hairline
        Text {
            id: capText
            anchors.centerIn: parent
            font.family: "Geist Mono"
            font.pixelSize: 11
            color: sidebar.textSecondary
        }
    }

    ColumnLayout {
        anchors { fill: parent; topMargin: 20; bottomMargin: 20; leftMargin: 12; rightMargin: 12 }
        spacing: 24

        Row {
            Layout.leftMargin: 8
            spacing: 10
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Repeater {
                    model: 4
                    Rectangle {
                        width: 6; height: 16; radius: 2
                        color: index % 2 === 0 ? sidebar.accent : "transparent"
                        border.width: index % 2 === 0 ? 0 : 1.5
                        border.color: sidebar.accent
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "framelace"
                font.family: "Geist"
                font.pixelSize: 17
                font.weight: Font.Medium
                color: sidebar.textPrimary
            }
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: navColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: navColumn
                width: parent.width
                spacing: 2

                NavRow {
                    text: qsTr("Consoles")
                    iconName: "consoles"
                    current: sidebar.atHome
                    onClicked: root.showMainView()
                }
                NavRow {
                    text: Chiaki.settings.psnAuthToken ? qsTr("Refresh PSN consoles") : qsTr("Remote over internet")
                    iconName: Chiaki.settings.psnAuthToken ? "refresh" : "globe"
                    onClicked: Chiaki.settings.psnAuthToken ? Chiaki.refreshPsnToken() : root.showPSNTokenDialog(false)
                }
                NavRow {
                    text: qsTr("Settings")
                    iconName: "sliders"
                    current: sidebar.inSettings
                    onClicked: sidebar.openSettings()
                }
                Repeater {
                    model: sidebar.inSettings ? sidebar.sections : []
                    NavRow {
                        required property var modelData
                        sub: true
                        deep: modelData.part !== ""
                        text: modelData.name
                        current: sidebar.page !== null && sidebar.page.currentTab === modelData.tab
                                 && (modelData.part === "" ? sidebar.lastPart === "" : sidebar.lastPart === modelData.part)
                        onClicked: sidebar.openSettings(modelData.tab, modelData.part)
                    }
                }
                NavRow {
                    visible: typeof Chiaki.createSteamShortcut === "function"
                    text: qsTr("Steam shortcut")
                    iconName: "link"
                    onClicked: root.showSteamShortcutDialog(false)
                }
            }
        }

        // Local discovery, as a quiet switch row
        AbstractButton {
            id: discoverRow
            Layout.fillWidth: true
            implicitHeight: 36
            focusPolicy: Qt.NoFocus
            onClicked: Chiaki.discoveryEnabled = !Chiaki.discoveryEnabled
            background: Rectangle { radius: 8; color: discoverRow.hovered ? sidebar.inkCard : "transparent" }
            contentItem: RowLayout {
                spacing: 10
                Image {
                    Layout.leftMargin: 10
                    width: 16; height: 16
                    sourceSize: Qt.size(16, 16)
                    source: "qrc:/icons/fl-radar.svg"
                }
                Text {
                    Layout.fillWidth: true
                    text: qsTr("Search local network")
                    font.family: "Geist"
                    font.pixelSize: 14
                    color: sidebar.textSecondary
                }
                Rectangle {
                    Layout.rightMargin: 6
                    width: 32; height: 20; radius: 10
                    color: Chiaki.discoveryEnabled ? sidebar.accent : sidebar.inkRaised
                    border.width: Chiaki.discoveryEnabled ? 0 : 1
                    border.color: Qt.rgba(238 / 255, 240 / 255, 245 / 255, 0.14)
                    Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Rectangle {
                        width: 14; height: 14; radius: 7
                        y: 3
                        x: Chiaki.discoveryEnabled ? 15 : 3
                        color: Chiaki.discoveryEnabled ? "#0b0d14" : sidebar.textSecondary
                        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.leftMargin: 8
            spacing: 12
            Row {
                spacing: 8
                Keycap { label: "L1"; anchors.verticalCenter: parent.verticalCenter }
                Keycap { label: sidebar.inSettings ? "R1" : "R3"; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: sidebar.inSettings ? qsTr("previous · next section") : qsTr("PIN · add console")
                    font.family: "Geist"
                    font.pixelSize: 12
                    color: sidebar.textMuted
                }
            }
            Text {
                text: "v" + Chiaki.updater.currentVersion + " · " + qsTr("fork of chiaki-ng")
                font.family: "Geist Mono"
                font.pixelSize: 12
                color: sidebar.textMuted
            }
            // An update stays visible everywhere, not only on the home screen
            AbstractButton {
                id: updateRow
                readonly property string st: Chiaki.updater.state
                visible: st === "available" || st === "downloading" || st === "installing" || st === "error"
                focusPolicy: Qt.NoFocus
                enabled: st === "available" || st === "error"
                onClicked: Chiaki.updater.install()
                contentItem: Text {
                    text: updateRow.st === "downloading" ? qsTr("Downloading %1 · %2%").arg(Chiaki.updater.latestVersion).arg(Math.round(Chiaki.updater.progress * 100))
                        : updateRow.st === "installing" ? qsTr("Installing %1").arg(Chiaki.updater.latestVersion)
                        : updateRow.st === "error" ? qsTr("Update failed · try again")
                        : qsTr("Update to %1").arg(Chiaki.updater.latestVersion)
                    font.family: "Geist"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    font.underline: updateRow.hovered && updateRow.enabled
                    color: sidebar.accent
                }
            }
        }
    }
}
