pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Modules.Plugins

PluginSettings {
    id: root
    pluginId: "customSystemTray"

    property var installedThemes: []

    Component.onCompleted: {
        const helper = Paths.strip(Qt.resolvedUrl("icon_theme.py"));
        Proc.runCommand(null, ["python3", helper, "list"], (output, code) => {
            if (code === 0 && output)
                root.installedThemes = JSON.parse(output);
        }, 0, 5000, root);
    }

    SelectionSetting {
        id: themeChooser
        settingKey: "iconTheme"
        label: I18n.trFor("customSystemTray", "Icon theme")
        description: I18n.trFor("customSystemTray", "Applies only to named icons in this tray.")
        defaultValue: "@dms"
        options: {
            const choices = [
                {
                    label: I18n.trFor("customSystemTray", "Follow DMS"),
                    value: "@dms"
                }
            ];
            for (const theme of root.installedThemes)
                choices.push({
                    label: theme,
                    value: theme
                });
            if (value && value !== "@dms" && !root.installedThemes.includes(value))
                choices.push({
                    label: value,
                    value: value
                });
            return choices;
        }
    }

    SliderSetting {
        settingKey: "iconSize"
        label: I18n.trFor("customSystemTray", "Icon size")
        description: I18n.trFor("customSystemTray", "0 follows the bar size. Larger icons are limited by bar thickness.")
        minimum: 0
        maximum: 48
        defaultValue: 0
        unit: "px"
    }

    SliderSetting {
        settingKey: "iconSpacing"
        label: I18n.trFor("customSystemTray", "Spacing")
        minimum: 0
        maximum: 20
        defaultValue: 4
        unit: "px"
    }

    SliderSetting {
        settingKey: "iconOpacity"
        label: I18n.trFor("customSystemTray", "Opacity")
        minimum: 10
        maximum: 100
        defaultValue: 100
        unit: "%"
    }

    SliderSetting {
        settingKey: "saturation"
        label: I18n.trFor("customSystemTray", "Saturation")
        description: I18n.trFor("customSystemTray", "Set to 0 for grayscale.")
        minimum: 0
        maximum: 100
        defaultValue: 100
        unit: "%"
    }

    SelectionSetting {
        id: coloring
        settingKey: "colorMode"
        label: I18n.trFor("customSystemTray", "Color mode")
        defaultValue: "original"
        options: [
            {
                label: I18n.trFor("customSystemTray", "Original colors"),
                value: "original"
            },
            {
                label: I18n.trFor("customSystemTray", "DMS accent"),
                value: "accent"
            },
            {
                label: I18n.trFor("customSystemTray", "Custom color"),
                value: "custom"
            }
        ]
    }

    ColorSetting {
        visible: coloring.value === "custom"
        settingKey: "iconColor"
        label: I18n.trFor("customSystemTray", "Tint color")
        defaultValue: "#8AADF4"
    }

    SliderSetting {
        visible: coloring.value !== "original"
        settingKey: "tintStrength"
        label: I18n.trFor("customSystemTray", "Tint intensity")
        minimum: 0
        maximum: 100
        defaultValue: 100
        unit: "%"
    }

    ToggleSetting {
        settingKey: "showPassive"
        label: I18n.trFor("customSystemTray", "Show passive items")
        description: I18n.trFor("customSystemTray", "Include apps that report a passive tray status.")
        defaultValue: false
    }

    ToggleSetting {
        settingKey: "showTooltip"
        label: I18n.trFor("customSystemTray", "Show tooltips")
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "showAttention"
        label: I18n.trFor("customSystemTray", "Mark items that need attention")
        defaultValue: true
    }
}
