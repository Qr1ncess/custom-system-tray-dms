pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Services.SystemTray
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Services

PluginComponent {
    id: root

    readonly property bool showPassive: pluginData.showPassive === true
    readonly property string iconTheme: pluginData.iconTheme && pluginData.iconTheme !== "@dms" ? pluginData.iconTheme : (IconThemeService.managedTheme || Quickshell.env("QS_ICON_THEME") || "")
    readonly property var availableItems: SystemTray.items.values.filter(item => !TrayMenuManager.isEnvHidden(item.id) && (root.showPassive || item.status !== Status.Passive))
    readonly property var savedOrder: Array.isArray(pluginData.trayOrder) ? pluginData.trayOrder : []
    readonly property var trayItems: {
        const ranks = new Map(savedOrder.map((appId, index) => [appId, index]));
        return availableItems.slice().sort((first, second) => (ranks.get(first.id) ?? ranks.size) - (ranks.get(second.id) ?? ranks.size));
    }

    readonly property bool collapseByDefault: pluginData.collapseTray === true
    readonly property bool revealInPopup: pluginData.trayRevealMode === "popup"
    readonly property var appVisibility: {
        const modes = new Map();
        for (const rule of Array.isArray(pluginData.appVisibility) ? pluginData.appVisibility : [])
            modes.set(rule?.appId, rule?.mode);
        return modes;
    }

    readonly property var pinnedItems: trayItems.filter(item => {
        const mode = appVisibility.get(item.id);
        return mode === "show" || (!collapseByDefault && mode !== "hide");
    })
    readonly property var foldedItems: trayItems.filter(item => !pinnedItems.includes(item))

    function moveIcon(source: var, target: var, folded: bool, after: bool) {
        if (!pluginService || !pluginId || !source?.id || !trayItems.includes(source) || (target && (!trayItems.includes(target) || source.id === target.id)))
            return;

        if (target) {
            const order = Array.from(new Set(savedOrder.concat(trayItems.map(item => item.id))));
            order.splice(order.indexOf(source.id), 1);
            order.splice(order.indexOf(target.id) + (after ? 1 : 0), 0, source.id);
            pluginService.savePluginData(pluginId, "trayOrder", order);
        }

        if (folded !== foldedItems.includes(source)) {
            const rules = Array.isArray(pluginData.appVisibility) ? pluginData.appVisibility.filter(rule => rule?.appId !== source.id) : [];
            rules.push({
                appId: source.id,
                title: source.title || source.tooltipTitle || source.id,
                mode: folded ? "hide" : "show"
            });
            pluginService.savePluginData(pluginId, "appVisibility", rules);
        }
    }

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
            property bool inlineExpanded: false
            property Item dragSource: null
            property point dragPosition
            readonly property var dropTarget: dragSource ? targetAt(dragPosition) : null
            readonly property string edge: root.axis?.edge ?? (vertical ? "left" : "top")
            readonly property bool arrowOnRight: !vertical && !root.revealInPopup && options.trayArrowSide === "right"
            readonly property bool hasFoldedItems: root.foldedItems.length > 0
            readonly property bool expanded: root.revealInPopup ? overflow.visible : inlineExpanded

            onHasFoldedItemsChanged: {
                if (!hasFoldedItems) {
                    overflow.visible = false;
                    inlineExpanded = false;
                }
            }

            Connections {
                target: root
                function onRevealInPopupChanged() {
                    overflow.visible = false;
                    strip.inlineExpanded = false;
                }
                function onCollapseByDefaultChanged() {
                    overflow.visible = false;
                    strip.inlineExpanded = false;
                }
            }

            readonly property real iconScale: strip.Screen.devicePixelRatio
            readonly property bool vertical: root.isVertical
            readonly property var options: root.pluginData
            readonly property string backgroundMode: options.backgroundMode || "system"
            readonly property color backgroundColor: options.backgroundColor || "#24212B"
            readonly property real backgroundAlpha: Math.max(0, Math.min(100, options.backgroundOpacity ?? 100)) / 100
            readonly property bool backgroundOff: backgroundMode === "off" || backgroundAlpha === 0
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
            readonly property var customIcons: {
                const overrides = Array.isArray(options.appIcons) ? options.appIcons : [];
                const urls = new Map();
                for (const item of overrides) {
                    if (typeof item?.icon === "string" && item.icon.startsWith("file:///"))
                        urls.set(item.appId, item.icon);
                }
                return urls;
            }

            // Apply padding to the along-bar axis only when there are icons beside the arrow.
            readonly property real paddingFactor: hasFoldedItems && !root.pinnedItems.length ? (root.revealInPopup ? 0 : inlineReveal.progress) : 1
            readonly property int arrowWidth: vertical && !squareCells ? targetSize : cellSize
            readonly property int arrowHeight: !vertical && !squareCells ? targetSize : cellSize

            implicitWidth: barRow.implicitWidth + 2 * horizontalPadding * (vertical ? 1 : paddingFactor)
            implicitHeight: barRow.implicitHeight + 2 * verticalPadding * (vertical ? paddingFactor : 1)

            function findPillHost() {
                for (let host = parent; host; host = host.parent) {
                    if (host.contentItem === strip && "enableBackgroundHover" in host) {
                        pillHost = host;
                        return;
                    }
                }
                pillHost = null;
            }

            function containsPoint(item: Item, point: point): bool {
                return item.visible && item.enabled && item.contains(item.mapFromGlobal(point.x, point.y));
            }

            function targetAt(point: point): var {
                // The arrow and overflow grid may be in different Wayland surfaces.
                if (containsPoint(arrow, point))
                    return {
                        item: arrow,
                        folded: !dragSource.folded
                    };
                if (overflow.visible && overflow.artworkVisible && containsPoint(popupScroll, point)) {
                    const target = popupGrid.targetAt(point, false);
                    if (target)
                        return target;
                }
                if (containsPoint(inlineReveal, point)) {
                    const target = foldedGrid.targetAt(point, strip.vertical);
                    if (target)
                        return target;
                }
                return pinnedGrid.targetAt(point, strip.vertical);
            }

            function updateDrag(source: Item, position: point) {
                if (!root.pluginService || !root.pluginId)
                    return;
                dragPosition = position;
                dragSource = source;
            }

            function finishDrag(source: Item, position: point) {
                if (dragSource !== source)
                    return;
                const target = targetAt(position);
                cancelDrag(source);
                if (target)
                    Qt.callLater(root.moveIcon, source.trayItem, target.item.trayItem ?? null, target.folded, target.after ?? false);
            }

            function cancelDrag(source: Item) {
                if (dragSource === source)
                    dragSource = null;
            }

            onParentChanged: Qt.callLater(findPillHost)
            Component.onCompleted: Qt.callLater(findPillHost)

            // DMS owns the pill background. Suppress its hover and press state for this widget only.
            Binding {
                target: strip.pillHost
                property: "enableBackgroundHover"
                value: false
            }

            Binding {
                target: strip.pillHost
                property: "widgetBackground"
                when: strip.pillHost !== null && (strip.backgroundMode !== "system" || strip.backgroundOff)
                value: !strip.backgroundOff
            }

            Binding {
                target: strip.pillHost
                property: "fillColor"
                when: strip.pillHost !== null && !strip.backgroundOff && (strip.backgroundMode === "custom" || strip.backgroundAlpha < 1)
                value: {
                    const base = strip.backgroundMode === "custom" ? strip.backgroundColor : strip.pillHost?.defaultFillColor ?? Qt.rgba(0, 0, 0, 0);
                    return Theme.withAlpha(base, base.a * strip.backgroundAlpha);
                }
            }

            Binding {
                target: strip.pillHost
                property: "barConfig"
                when: strip.pillHost !== null && strip.paddingFactor < 1
                value: Object.assign({}, root.barConfig ?? {}, {
                    widgetPadding: (root.barConfig?.widgetPadding ?? SettingsData.barWidgetPaddingDefault) * strip.paddingFactor
                })
            }

            Grid {
                id: barRow

                anchors.centerIn: parent
                columns: strip.vertical ? 1 : 3
                layoutDirection: strip.arrowOnRight ? Qt.RightToLeft : Qt.LeftToRight

                AbstractButton {
                    id: arrow

                    width: strip.arrowWidth
                    height: strip.arrowHeight
                    visible: strip.hasFoldedItems || strip.dragSource !== null
                    hoverEnabled: true
                    focusPolicy: Qt.TabFocus
                    text: strip.expanded ? I18n.trFor("customSystemTray", "Collapse tray") : I18n.trFor("customSystemTray", "Expand tray")
                    Accessible.name: text
                    Keys.onReturnPressed: clicked()
                    Keys.onEnterPressed: clicked()

                    onClicked: {
                        if (root.revealInPopup)
                            overflow.visible = !overflow.visible;
                        else
                            strip.inlineExpanded = !strip.inlineExpanded;
                    }

                    background: Rectangle {
                        radius: Theme.cornerRadiusS
                        color: strip.dropTarget?.item === arrow || arrow.down ? Theme.withAlpha(Theme.widgetTextColor, Theme.stateLayerPressed) : arrow.hovered || arrow.visualFocus ? Theme.withAlpha(Theme.widgetTextColor, Theme.stateLayerHover) : "transparent"
                        border.width: arrow.visualFocus || strip.dropTarget?.item === arrow ? Math.max(1, Theme.focusRingWidth) : 0
                        border.color: Theme.focusRingColor
                    }

                    contentItem: Item {
                        DIcon {
                            anchors.centerIn: parent
                            name: root.revealInPopup || strip.vertical ? (strip.expanded ? "keyboard_arrow_up" : "keyboard_arrow_down") : (strip.expanded !== strip.arrowOnRight ? "chevron_left" : "chevron_right")
                            color: Theme.widgetTextColor
                            size: Math.max(1, Math.min(strip.imageSize, 20))
                        }
                    }
                }

                Item {
                    id: inlineReveal

                    property bool artworkVisible: false
                    property real progress: strip.inlineExpanded && artworkVisible && !root.revealInPopup ? 1 : 0
                    visible: strip.hasFoldedItems && !root.revealInPopup
                    enabled: strip.inlineExpanded && artworkVisible
                    clip: true
                    width: strip.vertical ? foldedGrid.implicitWidth : (foldedGrid.implicitWidth + strip.iconSpacing) * progress
                    height: strip.vertical ? (foldedGrid.implicitHeight + strip.iconSpacing) * progress : foldedGrid.implicitHeight

                    Connections {
                        target: strip
                        function onInlineExpandedChanged() {
                            inlineReveal.artworkVisible = strip.inlineExpanded && foldedGrid.iconsReady;
                        }
                    }

                    Timer {
                        running: strip.inlineExpanded && !inlineReveal.artworkVisible
                        interval: 300
                        onTriggered: inlineReveal.artworkVisible = true
                    }

                    Behavior on progress {
                        enabled: !SettingsData.reduceMotion
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                    }

                    TrayIconGrid {
                        id: foldedGrid
                        dragController: strip
                        folded: true

                        onIconsReadyChanged: {
                            if (strip.inlineExpanded && iconsReady)
                                inlineReveal.artworkVisible = true;
                        }

                        x: strip.vertical || strip.arrowOnRight ? 0 : inlineReveal.width - width
                        y: strip.vertical ? inlineReveal.height - height : 0
                        // Keep the artwork alive while the clip is closed.
                        items: root.revealInPopup ? [] : root.foldedItems
                        options: strip.options
                        customIcons: strip.customIcons
                        iconTheme: root.iconTheme
                        edge: strip.edge
                        cellWidth: arrow.width
                        cellHeight: arrow.height
                        imageSize: strip.imageSize
                        iconScale: strip.iconScale
                        columns: strip.vertical ? 1 : Math.max(1, items.length)
                        spacing: strip.iconSpacing
                    }
                }

                Item {
                    readonly property int gap: arrow.visible ? strip.iconSpacing : 0
                    visible: root.pinnedItems.length > 0
                    width: pinnedGrid.implicitWidth + (strip.vertical ? 0 : gap)
                    height: pinnedGrid.implicitHeight + (strip.vertical ? gap : 0)

                    TrayIconGrid {
                        id: pinnedGrid
                        dragController: strip
                        folded: false
                        x: !strip.vertical && !strip.arrowOnRight ? parent.gap : 0
                        y: strip.vertical ? parent.gap : 0
                        items: root.pinnedItems
                        options: strip.options
                        customIcons: strip.customIcons
                        iconTheme: root.iconTheme
                        edge: strip.edge
                        cellWidth: arrow.width
                        cellHeight: arrow.height
                        imageSize: strip.imageSize
                        iconScale: strip.iconScale
                        columns: strip.vertical ? 1 : Math.max(1, items.length)
                        spacing: strip.iconSpacing
                    }
                }
            }

            PopupWindow {
                id: overflow

                property bool artworkVisible: false
                readonly property int padding: Theme.spacingS
                readonly property int popupCell: Math.max(30, strip.cellSize)
                readonly property int popupSpacing: strip.iconSpacing
                readonly property int popupColumns: Math.max(1, Math.min(root.foldedItems.length, 8, Math.floor(((strip.Screen.width || 640) - padding * 2 + popupSpacing) / (popupCell + popupSpacing))))
                readonly property int rows: Math.max(1, Math.ceil(root.foldedItems.length / popupColumns))
                readonly property int openingEdge: ({
                        top: Edges.Bottom,
                        bottom: Edges.Top,
                        left: Edges.Right,
                        right: Edges.Left
                    })[strip.edge] ?? Edges.Bottom

                visible: false
                color: "transparent"
                grabFocus: true
                anchor.item: arrow
                anchor.edges: openingEdge
                anchor.gravity: openingEdge
                anchor.adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide
                implicitWidth: padding * 2 + popupColumns * popupCell + (popupColumns - 1) * popupSpacing
                implicitHeight: Math.min((strip.Screen.height || 720) * 0.6, padding * 2 + rows * popupCell + (rows - 1) * popupSpacing)

                onVisibleChanged: artworkVisible = visible && popupGrid.iconsReady

                // Allow the first measurement once the popup has a window, with a bounded wait.
                Timer {
                    running: overflow.visible && !overflow.artworkVisible
                    interval: 300
                    onTriggered: overflow.artworkVisible = true
                }

                TrayPopupSurface {
                    anchors.fill: parent
                    shown: overflow.visible && overflow.artworkVisible
                    openingEdge: overflow.openingEdge
                    radius: Theme.cornerRadiusM
                    color: {
                        if (strip.backgroundOff)
                            return "transparent";
                        const base = strip.backgroundMode === "custom" ? strip.backgroundColor : Theme.readableSurface;
                        return Theme.withAlpha(base, base.a * strip.backgroundAlpha);
                    }
                    border.color: Theme.withAlpha(Theme.outlineVariant, Theme.outlineVariant.a * strip.backgroundAlpha)
                    border.width: strip.backgroundOff ? 0 : 1

                    Flickable {
                        id: popupScroll
                        anchors.fill: parent
                        anchors.margins: overflow.padding
                        clip: true
                        contentWidth: width
                        contentHeight: popupGrid.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        acceptedButtons: Qt.NoButton
                        focus: true

                        Keys.onEscapePressed: overflow.visible = false
                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }

                        TrayIconGrid {
                            id: popupGrid
                            dragController: strip
                            folded: true

                            onIconsReadyChanged: {
                                if (overflow.visible && iconsReady)
                                    overflow.artworkVisible = true;
                            }
                            items: root.revealInPopup ? root.foldedItems : []
                            options: strip.options
                            customIcons: strip.customIcons
                            iconTheme: root.iconTheme
                            edge: strip.edge
                            cellWidth: overflow.popupCell
                            cellHeight: overflow.popupCell
                            imageSize: strip.imageSize
                            iconScale: strip.iconScale
                            columns: overflow.popupColumns
                            spacing: overflow.popupSpacing
                        }
                    }
                }
            }
        }
    }
}
