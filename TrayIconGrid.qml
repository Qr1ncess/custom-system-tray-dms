pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.Common

Grid {
    id: root

    required property Item dragController
    required property bool folded
    required property var items
    required property var options
    required property var customIcons
    required property string iconTheme
    required property string edge
    required property int cellWidth
    required property int cellHeight
    required property real iconScale
    required property int imageSize

    readonly property color tintColor: options.colorMode === "custom" ? (options.iconColor || "#8AADF4") : Theme.primary

    readonly property bool iconsReady: {
        const icons = Array.from(children).filter(child => child instanceof TrayButton);
        return icons.length === items.length && icons.every(icon => icon.artworkReady);
    }

    function targetAt(position: point, vertical: bool): var {
        const point = mapFromGlobal(position.x, position.y);
        const button = childAt(point.x, point.y);
        if (!(button instanceof TrayButton) || !button.enabled || !button.trayItem.id || button.trayItem.id === dragController.dragSource?.trayItem?.id)
            return null;
        const trailingHalf = vertical ? point.y - button.y >= button.height / 2 : point.x - button.x >= button.width / 2;
        const after = vertical || effectiveLayoutDirection === Qt.LeftToRight ? trailingHalf : !trailingHalf;
        return {
            item: button,
            folded,
            after,
            vertical,
            trailingHalf
        };
    }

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

            dragController: root.dragController
            folded: root.folded
            contextMenu: trayMenu
            trayItem: modelData
            edge: root.edge
            width: root.cellWidth
            height: root.cellHeight
            imageSize: root.imageSize
            iconScale: root.iconScale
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
