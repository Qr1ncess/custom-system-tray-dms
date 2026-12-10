pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Modules.Settings.Widgets
import qs.Services

PluginSettings {
    id: root

    pluginId: "customSystemTray"

    property var installedThemes: []
    property int settingsRevision: 0

    readonly property string selectedTheme: setting("iconTheme", "@dms") || "@dms"
    readonly property bool autoIconSize: setting("autoIconSize", setting("iconSize", 0) === 0)
    readonly property bool autoGaps: setting("autoGaps", false)
    readonly property bool squareCells: setting("squareCells", true)
    readonly property string colorMode: setting("colorMode", "original")
    readonly property string backgroundMode: setting("backgroundMode", "system")
    readonly property color backgroundColor: setting("backgroundColor", "#24212B")
    readonly property color tintColor: {
        const value = setting("iconColor", "#8AADF4");
        return typeof value === "string" ? value : "#8AADF4";
    }
    readonly property var themeValues: {
        const themes = ["@dms"].concat(installedThemes);
        if (!themes.includes(selectedTheme))
            themes.push(selectedTheme);
        return themes;
    }

    function setting(key: string, fallback: var): var {
        void settingsRevision;
        return loadValue(key, fallback);
    }

    Component.onCompleted: {
        const helper = Paths.strip(Qt.resolvedUrl("icon_theme.py"));
        Proc.runCommand(null, ["python3", helper, "list"], (output, code) => {
            if (code === 0 && output)
                root.installedThemes = JSON.parse(output);
        }, 0, 5000, root);
    }

    QtObject {
        // PluginSettings reloads its direct children when plugin data changes.
        function loadValue() {
            ++root.settingsRevision;
        }
    }

    SettingsCard {
        title: I18n.trFor("customSystemTray", "Icons")
        collapsible: true

        SettingsDropdownRow {
            text: I18n.trFor("customSystemTray", "Icon theme")
            description: I18n.trFor("customSystemTray", "Use this theme for app icons when a match is available.")
            options: [I18n.trFor("customSystemTray", "Follow DMS")].concat(root.themeValues.slice(1))
            optionValues: root.themeValues
            currentValue: root.selectedTheme
            onValueChanged: value => root.saveValue("iconTheme", value)
        }

        SettingsButtonGroupRow {
            text: I18n.trFor("customSystemTray", "Icon variants")
            description: I18n.trFor("customSystemTray", "Prefer symbolic or monochrome artwork from the theme when available.")
            model: [I18n.trFor("customSystemTray", "Standard"), I18n.trFor("customSystemTray", "Prefer monochrome")]
            values: [false, true]
            value: root.setting("preferMonochrome", false)
            onValueSelected: value => root.saveValue("preferMonochrome", value)
        }

        SettingsToggleRow {
            text: I18n.trFor("customSystemTray", "Normalize visible icon size")
            description: I18n.trFor("customSystemTray", "Fit the visible artwork by trimming transparent margins.")
            checked: root.setting("normalizeIcons", true)
            onToggled: checked => root.saveValue("normalizeIcons", checked)
        }
    }

    SettingsCard {
        title: I18n.trFor("customSystemTray", "Layout")
        collapsible: true
        expanded: false

        SettingsButtonGroupRow {
            text: I18n.trFor("customSystemTray", "Icon size")
            description: I18n.trFor("customSystemTray", "Automatic size follows the DMS bar.")
            model: [I18n.trFor("customSystemTray", "Automatic"), I18n.trFor("customSystemTray", "Manual")]
            values: [true, false]
            value: root.autoIconSize
            onValueSelected: value => root.saveValue("autoIconSize", value)
        }

        SettingsSliderRow {
            visible: !root.autoIconSize
            text: I18n.trFor("customSystemTray", "Manual icon size")
            value: root.setting("iconSize", 0)
            minimum: 0
            maximum: 48
            minimumLabel: I18n.trFor("customSystemTray", "Bar size")
            unit: "px"
            onSliderValueChanged: value => root.saveValue("iconSize", value)
        }

        SettingsButtonGroupRow {
            text: I18n.trFor("customSystemTray", "Cell shape")
            model: [I18n.trFor("customSystemTray", "Square"), I18n.trFor("customSystemTray", "Fit bar")]
            values: [true, false]
            value: root.squareCells
            onValueSelected: value => root.saveValue("squareCells", value)
        }

        SettingsSliderRow {
            visible: root.squareCells
            text: I18n.trFor("customSystemTray", "Square size")
            description: I18n.trFor("customSystemTray", "Automatic size follows the icon size.")
            value: root.setting("squareSize", 0)
            minimum: 0
            maximum: 48
            minimumLabel: I18n.trFor("customSystemTray", "Automatic")
            unit: "px"
            onSliderValueChanged: value => root.saveValue("squareSize", value)
        }

        SettingsButtonGroupRow {
            text: I18n.trFor("customSystemTray", "Spacing and padding")
            description: I18n.trFor("customSystemTray", "Scale spacing and padding with the bar thickness.")
            model: [I18n.trFor("customSystemTray", "Automatic"), I18n.trFor("customSystemTray", "Manual")]
            values: [true, false]
            value: root.autoGaps
            onValueSelected: value => root.saveValue("autoGaps", value)
        }

        SettingsSliderRow {
            visible: !root.autoGaps
            text: I18n.trFor("customSystemTray", "Spacing between icons")
            value: root.setting("iconSpacing", 4)
            minimum: 0
            maximum: 20
            unit: "px"
            onSliderValueChanged: value => root.saveValue("iconSpacing", value)
        }

        SettingsSliderRow {
            visible: !root.autoGaps
            text: I18n.trFor("customSystemTray", "Left and right padding")
            value: root.setting("horizontalPadding", 0)
            minimum: 0
            maximum: 24
            unit: "px"
            onSliderValueChanged: value => root.saveValue("horizontalPadding", value)
        }

        SettingsSliderRow {
            visible: !root.autoGaps
            text: I18n.trFor("customSystemTray", "Top and bottom padding")
            value: root.setting("verticalPadding", 0)
            minimum: 0
            maximum: 24
            unit: "px"
            onSliderValueChanged: value => root.saveValue("verticalPadding", value)
        }
    }

    SettingsCard {
        title: I18n.trFor("customSystemTray", "Color and opacity")
        collapsible: true
        expanded: false

        SettingsButtonGroupRow {
            text: I18n.trFor("customSystemTray", "Color mode")
            model: [I18n.trFor("customSystemTray", "Original colors"), I18n.trFor("customSystemTray", "DMS accent"), I18n.trFor("customSystemTray", "Custom color")]
            values: ["original", "accent", "custom"]
            value: root.colorMode
            onValueSelected: value => root.saveValue("colorMode", value)
        }

        SettingsRow {
            visible: root.colorMode === "custom"
            title: I18n.trFor("customSystemTray", "Tint color")

            Row {
                spacing: Theme.spacingS
                anchors.verticalCenter: parent.verticalCenter

                DColorSwatch {
                    width: Theme.iconSize
                    height: width
                    swatchColor: root.tintColor
                    anchors.verticalCenter: parent.verticalCenter
                }

                DButton {
                    text: String(root.tintColor)
                    variant: "tonal"
                    Accessible.name: I18n.trFor("customSystemTray", "Tint color")
                    onClicked: {
                        const picker = PopoutService.colorPickerModal;
                        if (!picker)
                            return;
                        picker.selectedColor = root.tintColor;
                        picker.pickerTitle = I18n.trFor("customSystemTray", "Tint color");
                        picker.onColorSelectedCallback = color => root.saveValue("iconColor", String(color));
                        picker.show();
                    }
                }
            }
        }

        SettingsSliderRow {
            visible: root.colorMode !== "original"
            text: I18n.trFor("customSystemTray", "Tint intensity")
            value: root.setting("tintStrength", 100)
            minimum: 0
            maximum: 100
            unit: "%"
            onSliderValueChanged: value => root.saveValue("tintStrength", value)
        }

        SettingsSliderRow {
            text: I18n.trFor("customSystemTray", "Saturation")
            description: I18n.trFor("customSystemTray", "Set to 0 for grayscale.")
            value: root.setting("saturation", 100)
            minimum: 0
            maximum: 100
            unit: "%"
            onSliderValueChanged: value => root.saveValue("saturation", value)
        }

        SettingsSliderRow {
            text: I18n.trFor("customSystemTray", "Opacity")
            value: root.setting("iconOpacity", 100)
            minimum: 10
            maximum: 100
            unit: "%"
            onSliderValueChanged: value => root.saveValue("iconOpacity", value)
        }
    }

    SettingsCard {
        title: I18n.trFor("customSystemTray", "Background")
        collapsible: true
        expanded: false

        SettingsButtonGroupRow {
            text: I18n.trFor("customSystemTray", "Tray background")
            description: I18n.trFor("customSystemTray", "Applies to the tray widget and its hidden-icons popup.")
            model: [I18n.trFor("customSystemTray", "Follow DMS"), I18n.trFor("customSystemTray", "Custom color"), I18n.trFor("customSystemTray", "Off")]
            values: ["system", "custom", "off"]
            value: root.backgroundMode
            onValueSelected: value => root.saveValue("backgroundMode", value)
        }

        SettingsRow {
            visible: root.backgroundMode === "custom"
            title: I18n.trFor("customSystemTray", "Background color")

            Row {
                spacing: Theme.spacingS
                anchors.verticalCenter: parent.verticalCenter

                DColorSwatch {
                    width: Theme.iconSize
                    height: width
                    swatchColor: root.backgroundColor
                }

                DButton {
                    text: String(root.backgroundColor)
                    variant: "tonal"
                    Accessible.name: I18n.trFor("customSystemTray", "Background color")
                    onClicked: {
                        const picker = PopoutService.colorPickerModal;
                        if (!picker)
                            return;
                        picker.selectedColor = root.backgroundColor;
                        picker.pickerTitle = I18n.trFor("customSystemTray", "Background color");
                        picker.onColorSelectedCallback = color => root.saveValue("backgroundColor", String(color));
                        picker.show();
                    }
                }
            }
        }

        SettingsSliderRow {
            visible: root.backgroundMode !== "off"
            text: I18n.trFor("customSystemTray", "Background opacity")
            value: root.setting("backgroundOpacity", 100)
            minimum: 0
            maximum: 100
            unit: "%"
            onSliderValueChanged: value => root.saveValue("backgroundOpacity", value)
        }
    }

    SettingsCard {
        title: I18n.trFor("customSystemTray", "App overrides")
        collapsible: true
        expanded: false

        AppIconSettings {
            settings: root
            settingsRevision: root.settingsRevision
            themes: root.installedThemes
        }
    }

    SettingsCard {
        title: I18n.trFor("customSystemTray", "Tray behavior")
        collapsible: true
        expanded: false

        SettingsToggleRow {
            text: I18n.trFor("customSystemTray", "Always collapsed")
            description: I18n.trFor("customSystemTray", "Keep apps behind the tray arrow until you open it.")
            checked: root.setting("collapseTray", false)
            onToggled: checked => root.saveValue("collapseTray", checked)
        }

        SettingsButtonGroupRow {
            text: I18n.trFor("customSystemTray", "Tray arrow")
            description: I18n.trFor("customSystemTray", "Reveal hidden apps on the bar or in a popup.")
            model: [I18n.trFor("customSystemTray", "Side arrow"), I18n.trFor("customSystemTray", "Down arrow")]
            values: ["inline", "popup"]
            value: root.setting("trayRevealMode", "inline")
            onValueSelected: value => root.saveValue("trayRevealMode", value)
        }

        SettingsButtonGroupRow {
            visible: root.setting("trayRevealMode", "inline") !== "popup"
            text: I18n.trFor("customSystemTray", "Side arrow position")
            description: I18n.trFor("customSystemTray", "Place the arrow at either end of a horizontal tray.")
            model: [I18n.trFor("customSystemTray", "Left"), I18n.trFor("customSystemTray", "Right")]
            values: ["left", "right"]
            value: root.setting("trayArrowSide", "left")
            onValueSelected: value => root.saveValue("trayArrowSide", value)
        }

        SettingsButtonGroupRow {
            text: I18n.trFor("customSystemTray", "Context menu theme")
            description: I18n.trFor("customSystemTray", "Follow the DMS palette or choose a light or dark menu.")
            model: [I18n.trFor("customSystemTray", "Follow DMS"), I18n.trFor("customSystemTray", "Light"), I18n.trFor("customSystemTray", "Dark")]
            values: ["system", "light", "dark"]
            value: root.setting("menuTheme", "system")
            onValueSelected: value => root.saveValue("menuTheme", value)
        }

        SettingsToggleRow {
            text: I18n.trFor("customSystemTray", "Show passive items")
            description: I18n.trFor("customSystemTray", "Include apps that report a passive tray status.")
            checked: root.setting("showPassive", false)
            onToggled: checked => root.saveValue("showPassive", checked)
        }

        SettingsToggleRow {
            text: I18n.trFor("customSystemTray", "Show tooltips")
            checked: root.setting("showTooltip", true)
            onToggled: checked => root.saveValue("showTooltip", checked)
        }

        SettingsToggleRow {
            text: I18n.trFor("customSystemTray", "Mark items that need attention")
            checked: root.setting("showAttention", true)
            onToggled: checked => root.saveValue("showAttention", checked)
        }
    }
}
