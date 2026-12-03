import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import org.streetpea.chiaking

// Framelace home: consoles, update banner, frame generation at a glance.
// Design tokens (ink ramp, one cobalt accent, Geist) follow the Framelace direction:
// quiet chrome, richness only in the console card and the lace strip.
Pane {
    padding: 0
    id: consolePane

    readonly property color inkDeep: "#07080d"
    readonly property color inkPage: "#0b0d14"
    readonly property color inkCard: "#11141c"
    readonly property color inkRaised: "#1a1e28"
    readonly property color hairline: Qt.rgba(238 / 255, 240 / 255, 245 / 255, 0.08)
    readonly property color textPrimary: "#eef0f5"
    readonly property color textSecondary: "#a3a9b8"
    readonly property color textMuted: "#7a8296"
    readonly property color accent: "#6ea8ff"
    readonly property color positive: "#4cc38a"
    readonly property string sans: "Geist"
    readonly property string mono: "Geist Mono"

    background: Rectangle { color: consolePane.inkPage }

    StackView.onActivated: {
        forceActiveFocus(Qt.TabFocusReason);
        if(!Chiaki.autoConnect && !root.initialAsk && !Chiaki.window.directStream)
        {
            root.initialAsk = true;
            if(Chiaki.settings.addSteamShortcutAsk && (typeof Chiaki.createSteamShortcut === "function"))
                root.showRemindDialog(qsTr("Official Steam artwork + controller layout"), qsTr("Would you like to either create a new non-Steam game for Framelace\nor update an existing non-Steam game with the official artwork and controller layout?") + "\n\n" + qsTr("(Note: If you select no now and want to do this later, click the button or press R3 from the main menu.)"), false, () => root.showSteamShortcutDialog(true));
            else if(Chiaki.settings.remotePlayAsk)
            {
                if(!Chiaki.settings.psnRefreshToken || !Chiaki.settings.psnAuthToken || !Chiaki.settings.psnAuthTokenExpiry || !Chiaki.settings.psnAccountId)
                    root.showRemindDialog(qsTr("Remote Play via PSN"), qsTr("Would you like to connect to PSN?\nThis enables:\n- Automatic registration\n- Playing outside of your home network without port forwarding?") + "\n\n" + qsTr("(Note: If you select no now and want to do this later, go to the Config section of the settings.)"), true, () => root.showPSNTokenDialog(false));
                else
                    Chiaki.settings.remotePlayAsk = false;
            }
        }
    }
    Keys.onUpPressed: {
        if(hostsView.currentItem && hostsView.currentItem.visible)
        {
            hostsView.decrementCurrentIndex()
            while(!hostsView.currentItem.visible)
                hostsView.decrementCurrentIndex()
        }
    }
    Keys.onDownPressed: {
        if(hostsView.currentItem && hostsView.currentItem.visible)
        {
            hostsView.incrementCurrentIndex()
            while(!hostsView.currentItem.visible)
                 hostsView.incrementCurrentIndex()
        }
    }
    Keys.onMenuPressed: settingsButton.clicked()
    Keys.onReturnPressed: if (hostsView.currentItem) hostsView.currentItem.connectToHost()
    Keys.onYesPressed: if (hostsView.currentItem) hostsView.currentItem.wakeUpHost()
    Keys.onNoPressed: if (hostsView.currentItem) hostsView.currentItem.deleteHost()
    Keys.onEscapePressed: root.showConfirmDialog(qsTr("Quit"), qsTr("Are you sure you want to quit?"), () => Qt.quit())
    Keys.onPressed: (event) => {
        if (event.modifiers)
            return;
        switch (event.key) {
        case Qt.Key_PageUp:
            if (hostsView.currentItem) hostsView.currentItem.setConsolePin();
            event.accepted = true;
            break;
        case Qt.Key_PageDown:
            if (Chiaki.settings.psnAuthToken) Chiaki.refreshPsnToken();
            event.accepted = true;
            break;
        case Qt.Key_F1:
            if (typeof Chiaki.createSteamShortcut === "function") root.showSteamShortcutDialog(false);
            event.accepted = true;
            break;
        case Qt.Key_F2:
            root.showManualHostDialog();
            event.accepted = true;
            break;
        }
    }

    // ---- building blocks ------------------------------------------------

    // Press: a tiny scale down, released fast. One curve everywhere.
    component FlButton: AbstractButton {
        id: btn
        property string kind: "secondary"   // primary | secondary | quiet
        property string iconName: ""
        property string glyph: ""            // controller glyph shown while the card is focused
        focusPolicy: Qt.NoFocus
        implicitHeight: kind === "primary" ? 44 : 36
        implicitWidth: contentRow.implicitWidth + (kind === "quiet" ? 24 : 36)
        font.family: consolePane.sans
        font.pixelSize: kind === "primary" ? 15 : 14
        font.weight: kind === "primary" ? Font.Medium : Font.Normal
        scale: pressed ? 0.97 : 1.0
        Behavior on scale { NumberAnimation { duration: btn.pressed ? 90 : 160; easing.type: Easing.OutCubic } }
        background: Rectangle {
            radius: btn.kind === "primary" ? 10 : 8
            color: btn.kind === "primary" ? (btn.hovered ? "#ffffff" : consolePane.textPrimary)
                 : btn.kind === "secondary" ? (btn.hovered ? "#232836" : consolePane.inkRaised)
                 : (btn.hovered ? consolePane.inkRaised : "transparent")
            border.width: btn.kind === "secondary" ? 1 : 0
            border.color: consolePane.hairline
            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
        contentItem: Item {
            implicitWidth: contentRow.implicitWidth
            implicitHeight: contentRow.implicitHeight
            Row {
                id: contentRow
                anchors.centerIn: parent
                spacing: 8
                Image {
                    visible: btn.glyph !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18; height: 18
                    sourceSize: Qt.size(18, 18)
                    source: btn.glyph
                }
                Image {
                    visible: btn.iconName !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16; height: 16
                    sourceSize: Qt.size(16, 16)
                    source: btn.iconName === "" ? "" : "qrc:/icons/fl-" + btn.iconName + (btn.kind === "primary" ? "-ink" : "") + ".svg"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: btn.text
                    font: btn.font
                    color: btn.kind === "primary" ? consolePane.inkPage
                         : btn.kind === "quiet" ? consolePane.textSecondary : consolePane.textPrimary
                }
            }
        }
    }

    // The Framelace signature: filled tick = real frame, hollow tick = generated frame.
    component LaceStrip: Row {
        property int ticks: 12
        property int tickHeight: 18
        property color realColor: consolePane.textPrimary
        spacing: 3
        Repeater {
            model: parent.ticks
            Rectangle {
                width: 6
                height: parent.tickHeight
                radius: 2
                color: index % 2 === 0 ? parent.realColor : "transparent"
                border.width: index % 2 === 0 ? 0 : 1.5
                border.color: consolePane.accent
            }
        }
    }


    component SetupTile: AbstractButton {
        id: tile
        property string label
        property string value
        property string detail
        property bool accentValue: false
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 92
        focusPolicy: Qt.NoFocus
        onClicked: root.showSettingsDialog()
        scale: pressed ? 0.98 : 1.0
        Behavior on scale { NumberAnimation { duration: tile.pressed ? 90 : 160; easing.type: Easing.OutCubic } }
        background: Rectangle {
            radius: 12
            color: tile.hovered ? "#141822" : consolePane.inkCard
            border.width: 1
            border.color: consolePane.hairline
            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
        contentItem: ColumnLayout {
            spacing: 2
            Text {
                Layout.leftMargin: 16; Layout.topMargin: 14
                text: tile.label
                font.family: consolePane.sans
                font.pixelSize: 13
                color: consolePane.textMuted
            }
            Text {
                Layout.leftMargin: 16
                text: tile.value
                font.family: consolePane.sans
                font.pixelSize: 22
                font.weight: Font.Medium
                color: tile.accentValue ? consolePane.accent : consolePane.textPrimary
            }
            Text {
                Layout.leftMargin: 16; Layout.bottomMargin: 14
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: tile.detail
                font.family: consolePane.mono
                font.pixelSize: 12
                color: consolePane.textMuted
            }
        }
    }

    component NavRow: AbstractButton {
        id: nav
        property string iconName: ""
        property bool current: false
        focusPolicy: Qt.NoFocus
        implicitHeight: 36
        Layout.fillWidth: true
        background: Rectangle {
            radius: 8
            color: nav.current ? consolePane.inkRaised : (nav.hovered ? consolePane.inkCard : "transparent")
            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Rectangle {
                visible: nav.current
                anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 6; rightMargin: 6 }
                height: 1
                color: Qt.rgba(1, 1, 1, 0.06)
            }
        }
        contentItem: Row {
            leftPadding: 10
            spacing: 10
            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: 16; height: 16
                sourceSize: Qt.size(16, 16)
                source: "qrc:/icons/fl-" + nav.iconName + (nav.current ? "-on" : "") + ".svg"
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: nav.text
                font.family: consolePane.sans
                font.pixelSize: 14
                color: nav.current ? consolePane.textPrimary : consolePane.textSecondary
            }
        }
    }

    component Keycap: Rectangle {
        property alias label: capText.text
        implicitWidth: capText.implicitWidth + 12
        implicitHeight: 20
        radius: 5
        color: consolePane.inkRaised
        border.width: 1
        border.color: consolePane.hairline
        Text {
            id: capText
            anchors.centerIn: parent
            font.family: consolePane.mono
            font.pixelSize: 11
            color: consolePane.textSecondary
        }
    }

    // ---- layout ---------------------------------------------------------

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Sidebar
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 248
            color: consolePane.inkDeep

            Rectangle {
                anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
                width: 1
                color: consolePane.hairline
            }

            ColumnLayout {
                anchors { fill: parent; topMargin: 20; bottomMargin: 20; leftMargin: 12; rightMargin: 12 }
                spacing: 24

                Row {
                    Layout.leftMargin: 8
                    spacing: 10
                    LaceStrip {
                        anchors.verticalCenter: parent.verticalCenter
                        ticks: 4
                        tickHeight: 16
                        realColor: consolePane.accent
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "framelace"
                        font.family: consolePane.sans
                        font.pixelSize: 17
                        font.weight: Font.Medium
                        color: consolePane.textPrimary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    NavRow { text: qsTr("Consoles"); iconName: "consoles"; current: true }
                    NavRow {
                        text: Chiaki.settings.psnAuthToken ? qsTr("Refresh PSN consoles") : qsTr("Remote over internet")
                        iconName: Chiaki.settings.psnAuthToken ? "refresh" : "globe"
                        onClicked: Chiaki.settings.psnAuthToken ? Chiaki.refreshPsnToken() : root.showPSNTokenDialog(false)
                    }
                    NavRow {
                        id: settingsButton
                        text: qsTr("Settings")
                        iconName: "sliders"
                        onClicked: root.showSettingsDialog()
                    }
                    NavRow {
                        visible: typeof Chiaki.createSteamShortcut === "function"
                        text: qsTr("Steam shortcut")
                        iconName: "link"
                        onClicked: root.showSteamShortcutDialog(false)
                    }
                }

                Item { Layout.fillHeight: true }

                // Local discovery, as a quiet switch row
                AbstractButton {
                    id: discoverRow
                    Layout.fillWidth: true
                    implicitHeight: 36
                    focusPolicy: Qt.NoFocus
                    onClicked: Chiaki.discoveryEnabled = !Chiaki.discoveryEnabled
                    background: Rectangle { radius: 8; color: discoverRow.hovered ? consolePane.inkCard : "transparent" }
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
                            font.family: consolePane.sans
                            font.pixelSize: 14
                            color: consolePane.textSecondary
                        }
                        Rectangle {
                            Layout.rightMargin: 6
                            width: 32; height: 20; radius: 10
                            color: Chiaki.discoveryEnabled ? consolePane.accent : consolePane.inkRaised
                            border.width: Chiaki.discoveryEnabled ? 0 : 1
                            border.color: Qt.rgba(238 / 255, 240 / 255, 245 / 255, 0.14)
                            Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
                            Rectangle {
                                width: 14; height: 14; radius: 7
                                y: 3
                                x: Chiaki.discoveryEnabled ? 15 : 3
                                color: Chiaki.discoveryEnabled ? consolePane.inkPage : consolePane.textSecondary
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
                        Keycap { label: "R3"; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("PIN · add console")
                            font.family: consolePane.sans
                            font.pixelSize: 12
                            color: consolePane.textMuted
                        }
                    }
                    Text {
                        text: "v" + Chiaki.updater.currentVersion + " · " + qsTr("fork of chiaki-ng")
                        font.family: consolePane.mono
                        font.pixelSize: 12
                        color: consolePane.textMuted
                    }
                }
            }
        }

        // Content
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 32
            Layout.rightMargin: 32
            Layout.topMargin: 24
            Layout.maximumWidth: 1400
            spacing: 24

            // Update banner: "ask, one click to install"
            Rectangle {
                id: updateBanner
                readonly property string st: Chiaki.updater.state
                visible: st === "available" || st === "downloading" || st === "installing" || st === "error"
                Layout.fillWidth: true
                implicitHeight: 64
                radius: 12
                color: consolePane.inkCard
                border.width: 1
                border.color: consolePane.hairline

                RowLayout {
                    anchors { fill: parent; leftMargin: 16; rightMargin: 12 }
                    spacing: 16
                    Image {
                        width: 18; height: 18
                        sourceSize: Qt.size(18, 18)
                        source: "qrc:/icons/fl-download-accent.svg"
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            text: updateBanner.st === "error" ? qsTr("Update not installed")
                                : updateBanner.st === "downloading" ? qsTr("Downloading Framelace %1").arg(Chiaki.updater.latestVersion)
                                : updateBanner.st === "installing" ? qsTr("Installing, Framelace reopens in a moment")
                                : qsTr("Framelace %1 is ready").arg(Chiaki.updater.latestVersion)
                            font.family: consolePane.sans
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: consolePane.textPrimary
                        }
                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            visible: text !== ""
                            text: updateBanner.st === "error" ? Chiaki.updater.errorString
                                : updateBanner.st === "downloading" ? Math.round(Chiaki.updater.progress * 100) + "%"
                                : updateBanner.st === "installing" ? ""
                                : Chiaki.updater.summary
                            font.family: updateBanner.st === "downloading" ? consolePane.mono : consolePane.sans
                            font.pixelSize: 13
                            color: consolePane.textSecondary
                        }
                    }
                    FlButton {
                        visible: updateBanner.st === "available" || updateBanner.st === "error"
                        kind: "quiet"
                        text: qsTr("Later")
                        onClicked: Chiaki.updater.dismiss()
                    }
                    FlButton {
                        visible: updateBanner.st === "available" || updateBanner.st === "error"
                        kind: "primary"
                        implicitHeight: 36
                        text: updateBanner.st === "error" ? qsTr("Try again") : qsTr("Update")
                        onClicked: Chiaki.updater.install()
                    }
                }

                // Download progress as a hairline along the bottom edge
                Rectangle {
                    visible: updateBanner.st === "downloading"
                    anchors { left: parent.left; bottom: parent.bottom; leftMargin: 12; bottomMargin: 1 }
                    height: 2
                    radius: 1
                    width: (parent.width - 24) * Chiaki.updater.progress
                    color: consolePane.accent
                }
            }

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 16
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text {
                        text: qsTr("Consoles")
                        font.family: consolePane.sans
                        font.pixelSize: 32
                        font.weight: Font.Medium
                        color: consolePane.textPrimary
                    }
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: {
                            let total = 0, ready = 0;
                            for (let i = 0; i < hostsView.count; ++i) {
                                const h = Chiaki.hosts[i];
                                if (!h || !h.display) continue;
                                total++;
                                if (h.state === "ready") ready++;
                            }
                            if (total === 0) return qsTr("No consoles yet");
                            return (total === 1 ? qsTr("1 console") : qsTr("%1 consoles").arg(total))
                                 + (ready > 0 ? "  ·  " + qsTr("%1 ready").arg(ready) : "");
                        }
                        font.family: consolePane.sans
                        font.pixelSize: 14
                        color: consolePane.textSecondary
                    }
                }
                FlButton {
                    Layout.alignment: Qt.AlignBottom
                    text: qsTr("Add console")
                    iconName: "plus"
                    onClicked: root.showManualHostDialog()
                }
            }

            ListView {
                id: hostsView
                Layout.fillWidth: true
                Layout.fillHeight: true
                keyNavigationWraps: true
                clip: true
                spacing: 12
                model: Chiaki.hosts
                onCountChanged: {
                    if(!hostsView.currentItem)
                        hostsView.incrementCurrentIndex();
                    if(!hostsView.currentItem)
                        return;
                    if(!hostsView.currentItem.visible)
                    {
                        for(var i = 0; i < hostsView.count; i++)
                        {
                            hostsView.incrementCurrentIndex()
                            if(hostsView.currentItem.visible)
                            {
                                break;
                            }
                        }
                    }
                }

                delegate: ItemDelegate {
                    visible: modelData.display
                    id: delegate
                    width: ListView.view ? ListView.view.width : 0
                    height: modelData.display ? 248 : 0
                    highlighted: ListView.isCurrentItem
                    padding: 20
                    onClicked: connectToHost()
                    function connectToHost() {
                        if(modelData.discovered)
                            Chiaki.connectToHost(index, modelData.name);
                        else
                            Chiaki.connectToHost(index);
                    }
                    function wakeUpHost() {
                        if(!modelData.discovered && !modelData.duid)
                            Chiaki.wakeUpHost(index);
                    }
                    function deleteHost() {
                        if (modelData.manual)
                            root.showConfirmDialog(qsTr("Delete Console"), qsTr("Are you sure you want to delete this console?"), () => {Chiaki.deleteHost(index)});
                        else if (modelData.discovered && !modelData.registered)
                            root.showConfirmDialog(qsTr("Hide Console"), qsTr("Are you sure you want to hide this console?") + "\n\n" + qsTr("Note: You can unhide from the Consoles section of the Settings under Hidden Consoles"), () => Chiaki.hideHost(modelData.mac, modelData.name));
                    }
                    function setConsolePin() {
                        root.showConsolePinDialog(index);
                    }

                    readonly property bool ready: modelData.state === "ready"
                    readonly property bool standby: modelData.state === "standby"
                    readonly property bool linked: modelData.registered || modelData.duid

                    // Focus shows as a cobalt edge on the same card, so nothing moves.
                    background: Rectangle {
                        radius: 16
                        color: delegate.hovered && !delegate.highlighted ? "#141822" : consolePane.inkCard
                        border.width: 1
                        border.color: delegate.highlighted ? Qt.rgba(110 / 255, 168 / 255, 255 / 255, 0.55) : consolePane.hairline
                        Behavior on border.color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }

                    contentItem: RowLayout {
                        spacing: 24

                        Rectangle {
                            Layout.preferredWidth: 280
                            Layout.fillHeight: true
                            radius: 12
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#151925" }
                                GradientStop { position: 1.0; color: "#0b0d14" }
                            }
                            border.width: 1
                            border.color: consolePane.hairline
                            // floor line the console stands on
                            Rectangle {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 24; rightMargin: 24; bottomMargin: 28 }
                                height: 1
                                color: Qt.rgba(238 / 255, 240 / 255, 245 / 255, 0.06)
                            }
                            Image {
                                anchors { fill: parent; topMargin: 20; bottomMargin: 28; leftMargin: 24; rightMargin: 24 }
                                fillMode: Image.PreserveAspectFit
                                source: "image://svg/console-ps" + (modelData.ps5 ? "5" : "4") + (modelData.state == "standby" ? "#light_standby" : "#light_on")
                                sourceSize: Qt.size(width, height)
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 8

                            Row {
                                spacing: 8
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 8; height: 8; radius: 4
                                    color: delegate.ready ? consolePane.positive : "transparent"
                                    border.width: delegate.ready ? 0 : 1.5
                                    border.color: consolePane.textMuted
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.duid ? qsTr("Over the internet")
                                        : delegate.ready ? qsTr("Ready")
                                        : delegate.standby ? qsTr("Rest mode")
                                        : qsTr("Not found on this network")
                                    font.family: consolePane.sans
                                    font.pixelSize: 13
                                    color: consolePane.textSecondary
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: modelData.name || qsTr("Console")
                                font.family: consolePane.sans
                                font.pixelSize: 30
                                font.weight: Font.Medium
                                color: consolePane.textPrimary
                            }
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: {
                                    let parts = [];
                                    if (modelData.address)
                                        parts.push(Chiaki.settings.streamerMode ? qsTr("address hidden") : modelData.address);
                                    parts.push(modelData.registered ? qsTr("linked") : qsTr("not linked"));
                                    if (modelData.duid)
                                        parts.push(modelData.discovered ? qsTr("automatic linking available") : qsTr("PSN"));
                                    else
                                        parts.push(modelData.discovered ? (modelData.manual ? qsTr("found + manual") : qsTr("found")) : qsTr("manual"));
                                    if (modelData.app)
                                        parts.push(modelData.app);
                                    return parts.join("  ·  ");
                                }
                                font.family: consolePane.mono
                                font.pixelSize: 12
                                color: consolePane.textMuted
                            }

                            Item { Layout.fillHeight: true }

                        }

                        ColumnLayout {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: 168
                            spacing: 8
                            FlButton {
                                Layout.fillWidth: true
                                kind: "primary"
                                text: !delegate.linked ? qsTr("Link console")
                                    : qsTr("Play")
                                glyph: delegate.highlighted ? root.controllerButton("cross") : ""
                                onClicked: delegate.connectToHost()
                            }
                            FlButton {
                                Layout.fillWidth: true
                                visible: modelData.registered && !modelData.duid && !modelData.discovered
                                text: qsTr("Wake")
                                glyph: delegate.highlighted ? root.controllerButton("pyramid") : ""
                                onClicked: delegate.wakeUpHost()
                            }
                            Row {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 4
                                FlButton {
                                    visible: modelData.registered
                                    kind: "quiet"
                                    text: qsTr("PIN")
                                    onClicked: delegate.setConsolePin()
                                }
                                FlButton {
                                    visible: modelData.manual || (modelData.discovered && !modelData.registered)
                                    kind: "quiet"
                                    text: modelData.manual ? qsTr("Delete") : qsTr("Hide")
                                    onClicked: delegate.deleteHost()
                                }
                            }
                        }
                    }
                }

                // Nothing found yet
                ColumnLayout {
                    anchors.centerIn: parent
                    visible: hostsView.count === 0
                    spacing: 12
                    Image {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 160
                        Layout.preferredHeight: 120
                        opacity: 0.35
                        fillMode: Image.PreserveAspectFit
                        source: "image://svg/console-ps5#light_standby"
                        sourceSize: Qt.size(160, 120)
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Chiaki.discoveryEnabled ? qsTr("Looking for consoles on your network") : qsTr("Local search is off")
                        font.family: consolePane.sans
                        font.pixelSize: 15
                        color: consolePane.textPrimary
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Turn on Remote Play on the PS5, or add it by its address")
                        font.family: consolePane.sans
                        font.pixelSize: 13
                        color: consolePane.textSecondary
                    }
                }
            }

            // Stream setup at a glance; a click opens Settings
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 24
                spacing: 12
                readonly property var resNames: ["360p", "540p", "720p", "1080p"]
                SetupTile {
                    label: qsTr("Frame generation")
                    value: Chiaki.settings.frameGenEnabled ? qsTr("On") : qsTr("Off")
                    detail: Chiaki.settings.frameGenEnabled ? qsTr("30 → 60 fps") : qsTr("console frame rate")
                    accentValue: Chiaki.settings.frameGenEnabled
                }
                SetupTile {
                    label: qsTr("Resolution")
                    value: parent.resNames[Chiaki.settings.resolutionLocalPS5 - 1] || "1080p"
                    detail: qsTr("at home") + "  ·  " + (parent.resNames[Chiaki.settings.resolutionRemotePS5 - 1] || "720p") + " " + qsTr("remote")
                }
                SetupTile {
                    label: qsTr("Quality")
                    value: [qsTr("High"), qsTr("Balanced"), qsTr("Fast")][Chiaki.settings.frameGenQuality] || qsTr("High")
                    detail: qsTr("generated frames")
                }
                SetupTile {
                    visible: Qt.platform.os === "osx"
                    label: qsTr("Display")
                    value: Chiaki.settings.frameGenDisplayHz > 0 ? Chiaki.settings.frameGenDisplayHz + " Hz" : qsTr("Automatic")
                    detail: qsTr("while streaming")
                }
            }
        }
    }
}
