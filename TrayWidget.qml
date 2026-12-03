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

        Item {
            id: strip

            readonly property bool vertical: root.isVertical
            readonly property var options: root.pluginData
            readonly property bool squareCells: options.squareCells !== false
            readonly property int thickness: Math.max(1, Math.floor(root.widgetThickness))
            readonly property int crossPaddingLimit: Math.floor((thickness - 1) / 2)
            readonly property int horizontalPadding: Math.min(options.horizontalPadding ?? 0, vertical ? crossPaddingLimit : Infinity)
            readonly property int verticalPadding: Math.min(options.verticalPadding ?? 0, vertical ? Infinity : crossPaddingLimit)
            readonly property int targetSize: thickness - 2 * (vertical ? horizontalPadding : verticalPadding)
            readonly property int requestedIconSize: options.iconSize || root.iconSize
            readonly property int cellSize: Math.max(1, Math.min(targetSize, (squareCells ? options.squareSize : 0) || (requestedIconSize + 4)))
            readonly property int imageSize: Math.max(1, Math.min(cellSize, requestedIconSize))
            readonly property color tintColor: options.colorMode === "custom" ? (options.iconColor || "#8AADF4") : Theme.primary
            readonly property var customIcons: {
                const overrides = Array.isArray(options.appIcons) ? options.appIcons : [];
                const urls = new Map();
                for (const item of overrides) {
                    if (typeof item?.icon === "string" && item.icon.startsWith("file:///"))
                        urls.set(item.appId, item.icon);
                }
                return urls;
            }

            implicitWidth: grid.implicitWidth + 2 * horizontalPadding
            implicitHeight: grid.implicitHeight + 2 * verticalPadding

            Grid {
                id: grid

                anchors.centerIn: parent
                columns: strip.vertical ? 1 : Math.max(1, repeater.count)
                spacing: strip.options.iconSpacing ?? 4

                Repeater {
                    id: repeater
                    model: ScriptModel {
                        values: root.trayItems
                    }

                    TrayButton {
                        required property SystemTrayItem modelData

                        trayItem: modelData
                        edge: root.axis?.edge ?? (strip.vertical ? "left" : "top")
                        width: strip.vertical && !strip.squareCells ? strip.targetSize : strip.cellSize
                        height: !strip.vertical && !strip.squareCells ? strip.targetSize : strip.cellSize
                        imageSize: strip.imageSize
                        customIcon: strip.customIcons.get(modelData?.id) || ""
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
}
