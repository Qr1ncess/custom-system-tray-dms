pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.Common
import qs.DCommon.Widgets
import qs.Modals.FileBrowser
import qs.Modules.Plugins

Column {
    id: root

    required property PluginSettings settings
    required property var themes
    required property int settingsRevision

    property var savedIcons: []
    property var visibilityRules: []
    property string selectedId: ""
    property var pendingIcon: null
    property string failedAppId: ""
    property var pickerApp: null

    readonly property var applications: {
        const titles = new Map();
        for (const entry of savedIcons.concat(visibilityRules))
            titles.set(entry.appId, entry.title || entry.appId);
        for (const item of SystemTray.items.values) {
            if (item.id && !TrayMenuManager.isEnvHidden(item.id))
                titles.set(item.id, item.title || item.tooltipTitle || item.id);
        }
        return Array.from(titles, ([appId, title]) => ({
                    appId,
                    title
                })).sort((first, second) => first.title.localeCompare(second.title) || first.appId.localeCompare(second.appId));
    }
    readonly property var currentApp: applications.find(entry => entry.appId === selectedId) ?? applications[0] ?? null
    readonly property string currentVisibility: visibilityRules.find(rule => rule.appId === currentApp?.appId)?.mode ?? "default"
    readonly property var currentIcon: savedIcons.find(entry => entry.appId === currentApp?.appId) ?? null

    width: parent.width
    spacing: Theme.spacingS

    function loadValue() {
        const values = settings.loadValue("appIcons", []);
        savedIcons = Array.isArray(values) ? values.filter(entry => typeof entry?.appId === "string" && entry.appId && typeof entry.icon === "string" && entry.icon.startsWith("file:///")) : [];
        const rules = settings.loadValue("appVisibility", []);
        visibilityRules = Array.isArray(rules) ? rules.filter(rule => typeof rule?.appId === "string" && rule.appId && (rule.mode === "show" || rule.mode === "hide")) : [];
    }

    function setVisibility(mode: string) {
        if (!currentApp)
            return;
        const rules = visibilityRules.filter(rule => rule.appId !== currentApp.appId);
        if (mode !== "default")
            rules.push({
                appId: currentApp.appId,
                title: currentApp.title,
                mode
            });
        settings.saveValue("appVisibility", rules);
    }

    function saveIcon(appId: string, entry: var) {
        const updated = savedIcons.filter(icon => icon.appId !== appId);
        if (entry)
            updated.push(entry);
        settings.saveValue("appIcons", updated);
    }

    function chooseIcon(app: var, path: string) {
        if (path.startsWith("/"))
            selectIcon(app, "file://" + path.split("/").map(part => encodeURIComponent(part)).join("/"));
    }

    function selectIcon(app: var, icon: string) {
        if (!app || !icon.startsWith("file:///"))
            return;
        failedAppId = "";
        pendingIcon = {
            appId: app.appId,
            title: app.title,
            icon
        };
    }

    onSettingsRevisionChanged: loadValue()
    Component.onCompleted: loadValue()

    DDropdown {
        width: parent.width
        enabled: root.applications.length > 0
        text: I18n.trFor("customSystemTray", "Tray application")
        description: I18n.trFor("customSystemTray", "Choose an app to change its visibility or icon.")
        currentValue: root.currentApp?.appId ?? ""
        options: root.applications.map(entry => entry.title)
        optionValues: root.applications.map(entry => entry.appId)
        onValueChanged: appId => root.selectedId = appId
    }

    DDropdown {
        width: parent.width
        visible: !!root.currentApp
        text: I18n.trFor("customSystemTray", "Tray visibility")
        description: I18n.trFor("customSystemTray", "Hidden apps are available from the tray arrow.")
        currentValue: root.currentVisibility
        options: [I18n.trFor("customSystemTray", "Follow tray setting"), I18n.trFor("customSystemTray", "Always show"), I18n.trFor("customSystemTray", "Always hide")]
        optionValues: ["default", "show", "hide"]
        onValueChanged: mode => root.setVisibility(mode)
    }

    StyledText {
        width: parent.width
        visible: !root.currentApp
        color: Theme.surfaceVariantText
        font.pixelSize: Theme.fontSizeSmall
        text: I18n.trFor("customSystemTray", "Open an app with a tray icon to add it to the list.")
        wrapMode: Text.WordWrap
    }

    Row {
        width: parent.width
        visible: !!root.currentIcon && preview.status === Image.Ready
        spacing: Theme.spacingS

        Image {
            id: preview
            width: 24
            height: 24
            source: root.currentIcon?.icon ?? ""
            sourceSize: Qt.size(48, 48)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }

        StyledText {
            width: Math.max(0, parent.width - preview.width - parent.spacing)
            anchors.verticalCenter: preview.verticalCenter
            text: Paths.strip(preview.source).split("/").pop() || ""
            textFormat: Text.PlainText
            color: Theme.surfaceVariantText
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideMiddle
        }
    }

    StyledText {
        width: parent.width
        visible: !!root.currentApp && (root.failedAppId === root.currentApp.appId || preview.status === Image.Error)
        text: I18n.trFor("customSystemTray", "This image could not be loaded.")
        color: Theme.error
        font.pixelSize: Theme.fontSizeSmall
        wrapMode: Text.WordWrap
    }

    Flow {
        width: parent.width
        visible: !!root.currentApp
        spacing: Theme.spacingS

        DButton {
            text: I18n.trFor("customSystemTray", "Choose from themes")
            iconName: "image_search"
            variant: "tonal"
            enabled: !root.pendingIcon && !root.pickerApp && picker.item?.visible !== true && root.themes.length > 0
            onClicked: root.pickerApp = root.currentApp
        }

        DButton {
            text: I18n.trFor("customSystemTray", "Choose image")
            iconName: "folder_open"
            variant: "tonal"
            enabled: !root.pendingIcon && !root.pickerApp
            onClicked: {
                picker.active = true;
                if (picker.item) {
                    picker.item.application = root.currentApp;
                    picker.item.open();
                }
            }
        }

        DButton {
            text: I18n.trFor("customSystemTray", "Restore default icon")
            variant: "text"
            visible: !!root.currentIcon
            enabled: !root.pendingIcon
            onClicked: {
                root.failedAppId = "";
                root.saveIcon(root.currentApp.appId, null);
            }
        }
    }

    LazyLoader {
        active: !!root.pickerApp

        ThemeIconPicker {
            parentWindow: root.QsWindow.window
            themes: root.themes
            preferredTheme: root.settings.loadValue("iconTheme", "")
            applicationTitle: root.pickerApp?.title || ""
            onSelected: url => {
                root.selectIcon(root.pickerApp, url);
                root.pickerApp = null;
            }
            onCancelled: root.pickerApp = null
        }
    }

    LazyLoader {
        id: picker
        active: false

        FileBrowserModal {
            property var application: null
            browserTitle: I18n.trFor("customSystemTray", "Choose tray icon")
            bucket: "tray-icons"
            filters: ["*.svg", "*.png", "*.webp", "*.jpg", "*.jpeg", "*.ico", "*.xpm"]
            onFileSelected: path => root.chooseIcon(application, path)
        }
    }

    Image {
        id: validator
        visible: false
        source: root.pendingIcon?.icon ?? ""
        sourceSize: Qt.size(48, 48)
        asynchronous: true
        cache: false
        onStatusChanged: {
            const entry = root.pendingIcon;
            if (!entry || String(source) !== String(Qt.resolvedUrl(entry.icon)))
                return;
            if (status === Image.Ready) {
                root.pendingIcon = null;
                root.saveIcon(entry.appId, entry);
            } else if (status === Image.Error) {
                root.pendingIcon = null;
                root.failedAppId = entry.appId;
            }
        }
    }
}
