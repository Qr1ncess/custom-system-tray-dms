pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Common

Rectangle {
    id: root

    required property bool shown
    required property int openingEdge
    property real progress: 0

    opacity: progress
    scale: 0.92 + 0.08 * progress
    transformOrigin: ({
            [Edges.Top]: Item.Bottom,
            [Edges.Bottom]: Item.Top,
            [Edges.Left]: Item.Right,
            [Edges.Right]: Item.Left
        })[openingEdge] ?? Item.Center

    onShownChanged: updateEntrance()
    Component.onCompleted: updateEntrance()

    function updateEntrance() {
        entrance.stop();
        if (shown && !SettingsData.reduceMotion)
            entrance.start();
        else
            progress = shown ? 1 : 0;
    }

    NumberAnimation {
        id: entrance
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: 150
        easing.type: Easing.OutCubic
    }
}
