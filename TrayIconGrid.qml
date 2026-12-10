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
    readonly property var dropIndicator: dragController.dropTarget?.grid === root ? dragController.dropTarget : null

    readonly property bool iconsReady: {
        const icons = Array.from(children).filter(child => child instanceof TrayButton);
        return icons.length === items.length && icons.every(icon => icon.artworkReady);
    }

    function targetAt(position: point, vertical: bool): var {
        const point = mapFromGlobal(position.x, position.y);
        if (!visible || !enabled || !contains(point))
            return null;

        // Split each spacing gap between the cells on either side.
        const gap = vertical ? rowSpacing : columnSpacing;
        const halfGap = (gap >= 0 ? gap : spacing) / 2;
        const button = Array.from(children).find(child => child instanceof TrayButton && child.enabled && point.x >= child.x - (vertical ? 0 : halfGap) && point.x < child.x + child.width + (vertical ? 0 : halfGap) && point.y >= child.y - (vertical ? halfGap : 0) && point.y < child.y + child.height + (vertical ? halfGap : 0));
        if (!button)
            return null;

        const start = vertical ? button.y : button.x;
        const size = vertical ? button.height : button.width;
        const trailingHalf = (vertical ? point.y : point.x) >= start + size / 2;
        const after = vertical || effectiveLayoutDirection === Qt.LeftToRight ? trailingHalf : !trailingHalf;
        const neighbor = icons.itemAt(button.index + (after ? 1 : -1));
        const sameLine = neighbor && (vertical ? neighbor.x === button.x : neighbor.y === button.y);
        const sourceId = dragController.dragSource?.trayItem?.id;
        const target = button.trayItem.id === sourceId && sameLine ? neighbor : button;
        if (!target.trayItem.id || target.trayItem.id === sourceId)
            return null;

        const edge = trailingHalf ? start + size : start;
        return {
            item: target,
            grid: root,
            folded,
            after: target === button ? after : !after,
            vertical,
            center: sameLine ? edge + (trailingHalf ? halfGap : -halfGap) : edge + (trailingHalf ? -1 : 1)
        };
    }

    Item {
        // A zero-sized container keeps the marker out of the Grid layout.
        visible: root.dropIndicator !== null
        z: 1

        Rectangle {
            readonly property bool vertical: root.dropIndicator?.vertical === true
            width: vertical ? root.cellWidth : 2
            height: vertical ? 2 : root.cellHeight
            x: vertical ? root.dropIndicator?.item.x ?? 0 : (root.dropIndicator?.center ?? 1) - width / 2
            y: vertical ? (root.dropIndicator?.center ?? 1) - height / 2 : root.dropIndicator?.item.y ?? 0
            radius: 1
            color: Theme.primary
        }
    }

    TrayContextMenu {
        id: trayMenu
        themeMode: root.options.menuTheme || "system"
    }

    Repeater {
        id: icons

        model: ScriptModel {
            values: root.items
        }

        TrayButton {
            required property int index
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
