pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.Common

Grid {
    id: root

    required property var items
    required property var options
    required property var customIcons
    required property string iconTheme
    required property string edge
    required property int cellWidth
    required property int cellHeight
    required property int imageSize

    readonly property color tintColor: options.colorMode === "custom" ? (options.iconColor || "#8AADF4") : Theme.primary

    TrayContextMenu {
        id: trayMenu
        themeMode: root.options.menuTheme || "system"
    }

    Repeater {
        model: ScriptModel {
            values: root.items
        }

        TrayButton {
            required property SystemTrayItem modelData

            contextMenu: trayMenu
            trayItem: modelData
            edge: root.edge
            width: root.cellWidth
            height: root.cellHeight
            imageSize: root.imageSize
            normalizeIcon: root.options.normalizeIcons !== false
            customIcon: root.customIcons.get(modelData?.id) || ""
            iconTheme: root.iconTheme
            preferMonochrome: root.options.preferMonochrome === true
            iconOpacity: (root.options.iconOpacity ?? 100) / 100
            saturation: (root.options.saturation ?? 100) / 100 - 1
            tintEnabled: (root.options.colorMode || "original") !== "original"
            tintColor: root.tintColor
            tintStrength: (root.options.tintStrength ?? 100) / 100
            showTooltip: root.options.showTooltip !== false
            showAttention: root.options.showAttention !== false
        }
    }
}
