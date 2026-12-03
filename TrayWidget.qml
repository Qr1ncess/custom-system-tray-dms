pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.Common
import qs.Modules.Plugins

PluginComponent {
    id: root

    readonly property bool showPassive: pluginData.showPassive === true
    readonly property var trayItems: SystemTray.items.values.filter(item => !TrayMenuManager.isEnvHidden(item.id) && (root.showPassive || item.status !== Status.Passive))

    function updateVisibility() {
        setVisibilityOverride(trayItems.length > 0);
    }

    onTrayItemsChanged: updateVisibility()
    Component.onCompleted: updateVisibility()

    horizontalBarPill: isVertical ? null : tray
    verticalBarPill: isVertical ? tray : null

    Component {
        id: tray

        Grid {
            id: strip

            readonly property bool vertical: root.isVertical
            readonly property var options: root.pluginData
            // Keep the targets inside the bar, even if the configured icon size is larger.
            readonly property int targetSize: Math.max(1, Math.floor(root.widgetThickness))
            readonly property int imageSize: Math.max(1, Math.min(targetSize, options.iconSize || root.iconSize))
            readonly property color tintColor: options.colorMode === "custom" ? (options.iconColor || "#8AADF4") : Theme.primary

            columns: vertical ? 1 : Math.max(1, repeater.count)
            spacing: options.iconSpacing ?? 4

            Repeater {
                id: repeater
                model: ScriptModel {
                    values: root.trayItems
                }

                TrayButton {
                    required property SystemTrayItem modelData

                    trayItem: modelData
                    edge: root.axis?.edge ?? (strip.vertical ? "left" : "top")
                    width: strip.vertical ? strip.targetSize : Math.min(strip.targetSize, strip.imageSize + 4)
                    height: strip.vertical ? Math.min(strip.targetSize, strip.imageSize + 4) : strip.targetSize
                    imageSize: strip.imageSize
                    iconTheme: strip.options.iconTheme === "@dms" ? "" : (strip.options.iconTheme || "")
                    iconOpacity: (strip.options.iconOpacity ?? 100) / 100
                    saturation: (strip.options.saturation ?? 100) / 100 - 1
                    tintEnabled: (strip.options.colorMode || "original") !== "original"
                    tintColor: strip.tintColor
                    tintStrength: (strip.options.tintStrength ?? 100) / 100
                    showTooltip: strip.options.showTooltip !== false
                    showAttention: strip.options.showAttention !== false
                }
            }
        }
    }
}
