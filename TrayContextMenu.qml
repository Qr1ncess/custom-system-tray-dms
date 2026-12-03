pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Common
import qs.DCommon.Widgets

PopupWindow {
    id: root

    required property string themeMode
    property Item trigger: null
    property QsMenuHandle menuHandle: null
    property int edge: Edges.Bottom
    property var path: []
    readonly property bool followsPalette: themeMode === "system" || (themeMode === "light") === Theme.isLightMode
    readonly property bool light: themeMode === "light"
    readonly property var alternate: followsPalette ? null : Theme.wallpaperThemeData(light)
    readonly property color fallbackSurface: light ? "#faf8ff" : "#232329"
    readonly property color fallbackText: light ? "#1b1b22" : "#eceaf2"
    readonly property color variantSurface: alternate?.surfaceContainer ?? fallbackSurface
    readonly property color variantText: alternate?.surfaceText ?? fallbackText
    readonly property bool usableVariant: !followsPalette && Theme.isLightColor(variantSurface) === light && Theme.isLightColor(variantText) !== light
    readonly property color menuSurface: followsPalette ? Theme.readableSurface : usableVariant ? variantSurface : fallbackSurface
    readonly property color menuText: followsPalette ? Theme.surfaceText : usableVariant ? variantText : fallbackText
    readonly property int rowHeight: 34
    readonly property int separatorHeight: 9
    readonly property var entries: (path.length ? nestedMenu.children : mainMenu.children).values

    visible: false
    grabFocus: true
    color: "transparent"
    anchor.item: trigger
    anchor.edges: edge
    anchor.gravity: edge
    anchor.adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide
    implicitWidth: Math.min(440, entries.reduce((width, entry) => Math.max(width, metrics.advanceWidth(entry.text) + 64), 208))
    implicitHeight: 12 + Math.min((screen?.height ?? 720) * 0.65, Math.max(rowHeight, entries.reduce((height, entry) => height + (entry.isSeparator ? separatorHeight : rowHeight), 0)) + (path.length ? rowHeight : 0))

    function toggle(source: Item, handle: QsMenuHandle, popupEdge: int) {
        if (visible && trigger === source) {
            visible = false;
            return;
        }
        trigger = source;
        menuHandle = handle;
        edge = popupEdge;
        path = [];
        visible = true;
        list.forceActiveFocus();
    }

    function choose(entry: var) {
        if (!entry || entry.isSeparator || !entry.enabled)
            return;
        if (entry.hasChildren) {
            path = path.concat([entry]);
            list.currentIndex = -1;
        } else {
            entry.triggered();
            visible = false;
        }
    }

    function goBack() {
        if (!path.length) {
            visible = false;
            return;
        }
        path = path.slice(0, -1);
        list.currentIndex = -1;
        list.forceActiveFocus();
    }

    function moveSelection(direction: int) {
        const count = entries.length;
        let index = list.currentIndex < 0 ? (direction > 0 ? -1 : 0) : list.currentIndex;
        for (let attempt = 0; attempt < count; ++attempt) {
            index = (index + direction + count) % count;
            if (entries[index].enabled && !entries[index].isSeparator) {
                list.currentIndex = index;
                return;
            }
        }
    }

    onVisibleChanged: {
        if (!visible) {
            path = [];
            list.currentIndex = -1;
        }
    }
    onTriggerChanged: if (!trigger)
        visible = false
    onMenuHandleChanged: if (!menuHandle)
        visible = false

    QsMenuOpener {
        id: mainMenu
        menu: root.visible ? root.menuHandle : null
    }

    QsMenuOpener {
        id: nestedMenu
        menu: root.visible && root.path.length ? root.path[root.path.length - 1] : null
    }

    FontMetrics {
        id: metrics
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
    }

    TrayPopupSurface {
        anchors.fill: parent
        shown: root.visible
        openingEdge: root.edge
        radius: Theme.cornerRadiusM
        color: root.menuSurface
        border.color: Theme.withAlpha(root.menuText, 0.16)
        border.width: 1

        ItemDelegate {
            id: back
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 6
            height: visible ? root.rowHeight : 0
            visible: root.path.length > 0
            text: I18n.trFor("customSystemTray", "Back")
            contentItem: Text {
                text: "‹  " + back.text
                textFormat: Text.PlainText
                color: root.menuText
                font: metrics.font
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
                radius: Theme.cornerRadiusS
                color: back.hovered ? Theme.withAlpha(root.menuText, Theme.stateLayerHover) : "transparent"
            }
            onClicked: root.goBack()
        }

        Text {
            anchors.centerIn: parent
            visible: !root.entries.length && !root.path.length
            text: I18n.trFor("customSystemTray", "Loading menu…")
            color: root.menuText
            font: metrics.font
        }

        ListView {
            id: list
            anchors.top: back.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            anchors.bottomMargin: 6
            clip: true
            focus: true
            keyNavigationEnabled: false
            currentIndex: -1
            model: root.entries

            Keys.onUpPressed: root.moveSelection(-1)
            Keys.onDownPressed: root.moveSelection(1)
            Keys.onLeftPressed: root.goBack()
            Keys.onRightPressed: {
                if (root.entries[currentIndex]?.hasChildren)
                    root.choose(root.entries[currentIndex]);
            }
            Keys.onReturnPressed: root.choose(root.entries[currentIndex])
            Keys.onEnterPressed: root.choose(root.entries[currentIndex])
            Keys.onSpacePressed: root.choose(root.entries[currentIndex])
            Keys.onEscapePressed: root.goBack()

            delegate: ItemDelegate {
                id: row
                required property var modelData
                width: list.width
                height: modelData.isSeparator ? root.separatorHeight : root.rowHeight
                enabled: modelData.enabled && !modelData.isSeparator
                text: modelData.text
                onClicked: root.choose(modelData)

                background: Rectangle {
                    anchors.fill: parent
                    anchors.margins: row.modelData.isSeparator ? 4 : 0
                    radius: Theme.cornerRadiusS
                    color: row.modelData.isSeparator ? Theme.withAlpha(root.menuText, 0.18) : row.down ? Theme.withAlpha(root.menuText, Theme.stateLayerPressed) : row.hovered || (row.ListView.isCurrentItem && list.activeFocus) ? Theme.withAlpha(root.menuText, Theme.stateLayerHover) : "transparent"
                }

                contentItem: RowLayout {
                    visible: !row.modelData.isSeparator
                    spacing: Theme.spacingS

                    DIcon {
                        visible: row.modelData.buttonType !== 0
                        name: row.modelData.buttonType === 2 ? (row.modelData.checkState === Qt.Checked ? "radio_button_checked" : "radio_button_unchecked") : (row.modelData.checkState === Qt.Checked ? "check_box" : row.modelData.checkState === Qt.PartiallyChecked ? "indeterminate_check_box" : "check_box_outline_blank")
                        color: root.menuText
                        size: 16
                    }

                    Image {
                        visible: !!row.modelData.icon
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        source: row.modelData.icon
                        sourceSize: Qt.size(24, 24)
                        fillMode: Image.PreserveAspectFit
                    }

                    Text {
                        Layout.fillWidth: true
                        text: row.text
                        textFormat: Text.PlainText
                        font: metrics.font
                        color: row.enabled ? root.menuText : Theme.withAlpha(root.menuText, 0.5)
                        elide: Text.ElideRight
                    }

                    DIcon {
                        visible: row.modelData.hasChildren
                        name: "chevron_right"
                        color: root.menuText
                        size: 16
                    }
                }
            }
        }
    }
}
