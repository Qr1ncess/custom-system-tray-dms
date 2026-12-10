pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import qs.Common

Item {
    id: root

    required property Item dragController
    required property bool folded
    required property TrayContextMenu contextMenu
    required property SystemTrayItem trayItem
    required property string edge
    required property real iconScale
    required property int imageSize
    required property bool normalizeIcon
    required property string iconTheme
    required property bool preferMonochrome
    required property string customIcon
    required property real iconOpacity
    required property real saturation
    required property bool tintEnabled
    required property color tintColor
    required property real tintStrength
    required property bool showTooltip
    required property bool showAttention

    readonly property string title: trayItem?.tooltipTitle || trayItem?.title || trayItem?.id || "?"
    readonly property string icon: trayItem?.icon || ""
    readonly property var iconRequest: icon.match(/^image:\/\/icon\/([\w.+-]+)(?:\?|$)/)
    readonly property string iconName: iconRequest ? iconRequest[1] : ""
    readonly property string appIconDirectory: TrayMenuManager.iconRequest(icon)?.dir ?? ""
    readonly property string appId: {
        const id = (trayItem?.id || "").replace(/[-_]status[-_]icon[-_]\d+$/i, "");
        return /^(chrome|chromium|electron|appindicator|statusnotifieritem)$/i.test(id) ? "" : iconSlug(id);
    }
    readonly property string appLabel: (trayItem?.title || trayItem?.tooltipTitle || "").replace(/\s+\(\d+\)$/, "")
    readonly property var desktopEntry: {
        if (!DesktopEntries.applications.values.length)
            return null;
        return (appId && DesktopEntries.heuristicLookup(appId.toLowerCase())) || (appLabel && DesktopEntries.heuristicLookup(appLabel)) || (appLabel && DesktopEntries.byId(iconSlug(appLabel).toLowerCase())) || null;
    }
    readonly property var appNames: trayItem?.status === Status.NeedsAttention ? [] : [desktopEntry?.icon || "", desktopEntry?.id || "", appId, iconSlug(appLabel)].filter(name => name)
    readonly property int popupEdge: ({
            top: Edges.Bottom,
            bottom: Edges.Top,
            left: Edges.Right,
            right: Edges.Left
        })[edge] ?? Edges.Bottom
    readonly property string lookupKey: {
        if (!(iconTheme && (iconName || appNames.length)) && !(iconName && appIconDirectory))
            return "";
        const flags = preferMonochrome && trayItem?.status !== Status.NeedsAttention ? ["--prefer-monochrome"] : [];
        return JSON.stringify(flags.concat(["--", iconTheme, iconName, String(imageSize), String(Math.max(1, Math.ceil(iconScale))), appIconDirectory], appNames));
    }
    readonly property string nativeIcon: {
        if (appIconDirectory)
            return icon;
        if (iconName)
            return Paths.themedIconPath(iconName);
        if (icon.startsWith("image://icon//"))
            return "file://" + icon.slice("image://icon/".length);
        return icon.startsWith("/") ? "file://" + icon : icon;
    }

    readonly property int pixelSize: Math.ceil(imageSize * iconScale)
    readonly property string defaultIcon: themeIcon && themeIcon !== failedThemeIcon ? themeIcon : nativeIcon
    readonly property string displayedIcon: customIcon && customIcon !== failedCustomIcon ? customIcon : defaultIcon

    readonly property bool artworkReady: !lookupPending && (!displayedIcon || artwork.status === Image.Error || (artwork.status === Image.Ready && (!normalizeIcon || trimLoader.item?.ready === true)))

    property bool lookupPending: false
    property string themeIcon: ""
    property string failedThemeIcon: ""
    property string failedCustomIcon: ""
    property bool tooltipVisible: false
    readonly property var dropIndicator: dragController.dropTarget?.item === root ? dragController.dropTarget : null

    onCustomIconChanged: failedCustomIcon = ""

    function iconSlug(value: string): string {
        return value.trim().replace(/\.desktop$/i, "").replace(/[^\w.+-]+/g, "-").replace(/^-+|-+$/g, "");
    }

    onLookupKeyChanged: {
        lookupPending = lookupKey !== "";
        themeIcon = "";
        failedThemeIcon = "";
        lookupDelay.restart();
    }

    Timer {
        id: lookupDelay
        interval: 80
        onTriggered: {
            const request = root.lookupKey;
            if (!request)
                return;
            const helper = Paths.strip(Qt.resolvedUrl("icon_theme.py"));
            Proc.runCommand(null, ["python3", helper, "lookup"].concat(JSON.parse(request)), (output, code) => {
                if (request !== root.lookupKey)
                    return;
                if (code === 0)
                    root.themeIcon = output.trim();
                root.lookupPending = false;
            }, 0, 5000, root);
        }
    }

    function openMenu(x: real, y: real) {
        if (trayItem.hasMenu) {
            tooltipVisible = false;
            contextMenu.toggle(root, trayItem.menu, popupEdge);
        } else if (trayItem.id) {
            const pos = mapToGlobal(x, y);
            TrayMenuManager.callContextMenuFallback(trayItem.id, Math.round(pos.x), Math.round(pos.y));
        }
    }

    function activate(x: real, y: real) {
        if (trayItem.onlyMenu)
            openMenu(x, y);
        else
            trayItem.activate();
    }

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.title
    Accessible.onPressAction: root.activate(width / 2, height / 2)

    Keys.onReturnPressed: root.activate(width / 2, height / 2)
    Keys.onEnterPressed: root.activate(width / 2, height / 2)
    Keys.onSpacePressed: root.activate(width / 2, height / 2)
    Keys.onMenuPressed: root.openMenu(width / 2, height / 2)

    Item {
        id: iconBox
        anchors.centerIn: parent
        width: root.imageSize
        height: root.imageSize
        opacity: root.iconOpacity * (root.dragController.dragSource === root ? 0.45 : 1)

        Item {
            anchors.fill: parent
            clip: true
            layer.enabled: root.saturation !== 0 || (root.tintEnabled && root.tintStrength > 0)
            layer.effect: MultiEffect {
                saturation: root.saturation
                colorization: root.tintEnabled ? root.tintStrength : 0
                colorizationColor: root.tintColor
            }

            Image {
                id: artwork

                readonly property rect bounds: trimLoader.item?.bounds ?? Qt.rect(0, 0, 1, 1)
                readonly property real fullSize: Math.max(1, implicitWidth, implicitHeight)
                readonly property real visibleSize: Math.max(fullSize / 4, implicitWidth * bounds.width, implicitHeight * bounds.height)
                width: implicitWidth * iconBox.width / visibleSize
                height: implicitHeight * iconBox.height / visibleSize
                x: iconBox.width / 2 - width * (bounds.x + bounds.width / 2)
                y: iconBox.height / 2 - height * (bounds.y + bounds.height / 2)
                asynchronous: true
                retainWhileLoading: true
                sourceSize: Qt.size(root.pixelSize * (root.normalizeIcon ? 2 : 1), root.pixelSize * (root.normalizeIcon ? 2 : 1))
                source: root.displayedIcon
                visible: status === Image.Ready || (status === Image.Loading && implicitWidth > 0)
                onStatusChanged: {
                    if (status !== Image.Error)
                        return;
                    if (root.customIcon && String(source) === String(Qt.resolvedUrl(root.customIcon)))
                        root.failedCustomIcon = root.customIcon;
                    else if (root.themeIcon && String(source) === String(Qt.resolvedUrl(root.themeIcon)))
                        root.failedThemeIcon = root.themeIcon;
                }
            }
        }

        Loader {
            id: trimLoader
            active: root.normalizeIcon && !!root.displayedIcon
            sourceComponent: IconBounds {
                iconSource: artwork.source
            }
        }

        Text {
            anchors.centerIn: parent
            visible: !artwork.visible
            text: root.title.charAt(0).toUpperCase()
            textFormat: Text.PlainText
            color: root.tintEnabled ? root.tintColor : Theme.surfaceText
            font.pixelSize: Math.max(1, root.imageSize * 0.7)
            font.weight: Font.DemiBold
        }

        Rectangle {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: Math.max(3, Math.round(root.imageSize / 4))
            height: width
            radius: width / 2
            color: Theme.error
            visible: root.showAttention && root.trayItem?.status === Status.NeedsAttention
        }
    }

    Rectangle {
        visible: root.dropIndicator !== null
        readonly property bool vertical: root.dropIndicator?.vertical === true
        readonly property real center: root.dropIndicator?.center ?? 0
        width: vertical ? root.width : 2
        height: vertical ? 2 : root.height
        // The grid supplies the insertion slot in its own coordinates.
        x: vertical ? 0 : center - root.x - width / 2
        y: vertical ? center - root.y - height / 2 : 0
        z: 1
        radius: 1
        color: Theme.primary
    }

    MouseArea {
        id: mouse
        property bool leftPress: false
        property bool dragged: false

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: dragged && pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        drag.target: leftPress && root.trayItem.id ? dragProxy : null

        Item {
            id: dragProxy
        }

        onPressed: event => {
            root.tooltipVisible = false;
            leftPress = event.button === Qt.LeftButton;
            dragged = false;
        }
        onPositionChanged: event => {
            if (drag.active) {
                dragged = true;
                root.dragController.updateDrag(root, mapToGlobal(event.x, event.y));
            }
        }
        onReleased: event => {
            if (dragged)
                root.dragController.finishDrag(root, mapToGlobal(event.x, event.y));
            leftPress = false;
        }
        onCanceled: {
            root.dragController.cancelDrag(root);
            leftPress = false;
        }
        onClicked: event => {
            if (dragged)
                return;
            if (event.button === Qt.RightButton)
                root.openMenu(event.x, event.y);
            else if (event.button === Qt.MiddleButton)
                root.trayItem.secondaryActivate();
            else
                root.activate(event.x, event.y);
        }

        onWheel: event => {
            const delta = event.angleDelta;
            const horizontal = Math.abs(delta.x) > Math.abs(delta.y);
            if (delta.x === 0 && delta.y === 0) {
                event.accepted = false;
                return;
            }
            root.trayItem.scroll(horizontal ? delta.x : delta.y, horizontal);
        }

        onExited: root.tooltipVisible = false
    }

    Timer {
        running: root.showTooltip && mouse.containsMouse && !mouse.pressed && !root.contextMenu.visible && !root.dragController.dragSource
        interval: 650
        onTriggered: root.tooltipVisible = true
    }

    Loader {
        active: root.tooltipVisible && root.showTooltip && root.visible
        sourceComponent: PopupWindow {
            anchor.item: root
            anchor.edges: root.popupEdge
            anchor.gravity: root.popupEdge
            implicitWidth: label.width + 16
            implicitHeight: label.implicitHeight + 8
            visible: true
            color: "transparent"
            mask: Region {}

            Rectangle {
                anchors.fill: parent
                radius: Theme.cornerRadiusXS
                color: Theme.tooltipSurface

                Text {
                    id: label
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, 340)
                    elide: Text.ElideRight
                    text: root.title.replace(/\s+/g, " ")
                    textFormat: Text.PlainText
                    color: Theme.tooltipText
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }
    }
}
