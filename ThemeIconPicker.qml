pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets

DFloatingWindow {
    id: root

    required property var themes
    required property string preferredTheme
    required property string applicationTitle
    property string selectedTheme: ""
    property var results: []
    property bool busy: false
    property bool failed: false
    readonly property string theme: selectedTheme || (themes.includes(preferredTheme) ? preferredTheme : (themes.includes("Papirus") ? "Papirus" : (themes[0] || "")))
    readonly property string query: search.text.trim()

    signal selected(string url)
    signal cancelled

    title: I18n.trFor("customSystemTray", "Choose an icon for %1").arg(applicationTitle)
    implicitWidth: Math.min(560, screen?.width || 560)
    implicitHeight: heightWithin(540, 32)
    minimumSize: Qt.size(Math.min(320, screen?.width || 320), heightWithin(280, 32))
    visible: true

    onClosed: cancelled()

    FloatingWindowControls {
        id: windowControls
        targetWindow: root
    }

    function scheduleSearch() {
        if (!theme)
            return;
        busy = true;
        failed = false;
        results = [];
        searchDelay.restart();
    }

    onThemeChanged: scheduleSearch()
    onQueryChanged: scheduleSearch()
    Component.onCompleted: {
        scheduleSearch();
        Qt.callLater(() => search.forceActiveFocus());
    }

    Timer {
        id: searchDelay
        interval: 220
        onTriggered: {
            const theme = root.theme;
            const query = root.query;
            const helper = Paths.strip(Qt.resolvedUrl("icon_theme.py"));
            Proc.runCommand(null, ["python3", helper, "catalog", "--", theme, query], (output, code) => {
                if (theme !== root.theme || query !== root.query)
                    return;
                root.busy = false;
                root.failed = code !== 0 || !output;
                root.results = root.failed ? [] : JSON.parse(output);
                iconList.positionViewAtBeginning();
            }, 0, 5000, root);
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacingS
        focus: true
        Keys.onEscapePressed: root.cancelled()

        DWindowHeader {
            Layout.fillWidth: true
            controls: windowControls
            title: root.title
            onCloseRequested: root.cancelled()
        }

        DDropdown {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacingL
            Layout.rightMargin: Theme.spacingL
            text: I18n.trFor("customSystemTray", "Icon set")
            currentValue: root.theme
            options: root.themes
            onValueChanged: value => root.selectedTheme = value
        }

        DTextField {
            id: search
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacingL
            Layout.rightMargin: Theme.spacingL
            leftIconName: "search"
            placeholderText: I18n.trFor("customSystemTray", "Search icons by name")
            showClearButton: true
        }

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacingL
            Layout.rightMargin: Theme.spacingL
            visible: root.busy || root.results.length === 0
            text: root.busy ? I18n.trFor("customSystemTray", "Loading icons…") : root.failed ? I18n.trFor("customSystemTray", "Could not read the icon set.") : I18n.trFor("customSystemTray", "No matching icons.")
            color: Theme.surfaceVariantText
            font.pixelSize: Theme.fontSizeSmall
            wrapMode: Text.WordWrap
        }

        ListView {
            id: iconList
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacingL
            Layout.rightMargin: Theme.spacingL
            Layout.fillHeight: true
            Layout.bottomMargin: Theme.spacingL
            clip: true
            model: root.results

            delegate: Item {
                id: result
                required property var modelData
                width: iconList.width
                height: 37

                Image {
                    id: preview
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    height: 24
                    fillMode: Image.PreserveAspectFit
                    sourceSize: Qt.size(48, 48)
                    asynchronous: true
                    source: result.modelData.url
                }

                DButton {
                    anchors.left: preview.right
                    anchors.leftMargin: Theme.spacingS
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    maximumWidth: parent.width - preview.width - Theme.spacingS
                    text: result.modelData.name
                    variant: "text"
                    enabled: preview.status !== Image.Error
                    onClicked: root.selected(result.modelData.url)
                }
            }
        }
    }
}
