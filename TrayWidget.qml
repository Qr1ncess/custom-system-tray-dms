pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.Common
import qs.Modules.Plugins
import qs.Services

PluginComponent {
    id: root

    readonly property bool showPassive: pluginData.showPassive === true
    readonly property string iconTheme: pluginData.iconTheme && pluginData.iconTheme !== "@dms" ? pluginData.iconTheme : (IconThemeService.managedTheme || Quickshell.env("QS_ICON_THEME") || "")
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

            property Item pillHost: null

            readonly property bool vertical: root.isVertical
            readonly property var options: root.pluginData
            readonly property bool squareCells: options.squareCells !== false
            readonly property int thickness: Math.max(1, Math.floor(root.widgetThickness))
            readonly property int crossPaddingLimit: Math.floor((thickness - 1) / 2)
            readonly property bool autoGaps: options.autoGaps === true
            readonly property int autoMainPadding: Math.round(thickness * 0.12)
            readonly property int autoCrossPadding: Math.round(thickness * 0.07)
            readonly property int horizontalPadding: Math.min(autoGaps ? (vertical ? autoCrossPadding : autoMainPadding) : (options.horizontalPadding ?? 0), vertical ? crossPaddingLimit : Infinity)
            readonly property int verticalPadding: Math.min(autoGaps ? (vertical ? autoMainPadding : autoCrossPadding) : (options.verticalPadding ?? 0), vertical ? Infinity : crossPaddingLimit)
            readonly property int iconSpacing: autoGaps ? Math.max(1, Math.round(thickness * 0.12)) : (options.iconSpacing ?? 4)
            readonly property int targetSize: thickness - 2 * (vertical ? horizontalPadding : verticalPadding)
            readonly property int requestedIconSize: options.autoIconSize === true ? root.iconSize : (options.iconSize || root.iconSize)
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

            function findPillHost() {
                for (let host = parent; host; host = host.parent) {
                    if (host.contentItem === strip && "enableBackgroundHover" in host) {
                        pillHost = host;
                        return;
                    }
                }
                pillHost = null;
            }

            onParentChanged: Qt.callLater(findPillHost)
            Component.onCompleted: Qt.callLater(findPillHost)

            // DMS owns the pill background. Suppress its hover and press state for this widget only.
            Binding {
                target: strip.pillHost
                property: "enableBackgroundHover"
                value: false
            }

            TrayContextMenu {
                id: stripMenu
                themeMode: strip.options.menuTheme || "system"
            }

            Grid {
                id: grid

                anchors.centerIn: parent
                columns: strip.vertical ? 1 : Math.max(1, repeater.count)
                spacing: strip.iconSpacing

                Repeater {
                    id: repeater
                    model: ScriptModel {
                        values: root.trayItems
                    }

                    TrayButton {
                        required property SystemTrayItem modelData

                        contextMenu: stripMenu
                        trayItem: modelData
                        edge: root.axis?.edge ?? (strip.vertical ? "left" : "top")
                        width: strip.vertical && !strip.squareCells ? strip.targetSize : strip.cellSize
                        height: !strip.vertical && !strip.squareCells ? strip.targetSize : strip.cellSize
                        imageSize: strip.imageSize
                        normalizeIcon: strip.options.normalizeIcons !== false
                        customIcon: strip.customIcons.get(modelData?.id) || ""
                        iconTheme: root.iconTheme
                        preferMonochrome: strip.options.preferMonochrome === true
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
