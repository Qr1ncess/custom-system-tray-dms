pragma ComponentBehavior: Bound

import QtQuick

Canvas {
    id: root

    required property url iconSource
    readonly property rect untrimmed: Qt.rect(0, 0, 1, 1)
    property rect bounds: untrimmed
    property url loadedSource: ""

    width: 64
    height: 64
    opacity: 0

    function loadSource() {
        if (!available)
            return;
        if (String(loadedSource))
            unloadImage(loadedSource);
        bounds = untrimmed;
        loadedSource = iconSource;
        if (String(loadedSource)) {
            loadImage(loadedSource, Qt.size(width, height));
            if (isImageLoaded(loadedSource))
                requestPaint();
        }
    }

    onAvailableChanged: loadSource()
    onIconSourceChanged: loadSource()
    onImageLoaded: {
        if (isImageLoaded(loadedSource))
            requestPaint();
    }

    onPaint: {
        const ctx = getContext("2d");
        if (!ctx || !isImageLoaded(loadedSource))
            return;
        ctx.clearRect(0, 0, width, height);
        ctx.drawImage(loadedSource, 0, 0, width, height);
        const pixels = ctx.getImageData(0, 0, width, height).data;
        let left = width, top = height, right = -1, bottom = -1;
        for (let y = 0; y < height; ++y) {
            for (let x = 0; x < width; ++x) {
                // Ignore faint shadows and keep one sample around antialiased edges.
                if (pixels[(y * width + x) * 4 + 3] < 32)
                    continue;
                left = Math.min(left, x);
                top = Math.min(top, y);
                right = Math.max(right, x);
                bottom = y;
            }
        }
        if (right < left)
            return;
        left = Math.max(0, left - 1);
        top = Math.max(0, top - 1);
        bounds = Qt.rect(left / width, top / height, (Math.min(width, right + 2) - left) / width, (Math.min(height, bottom + 2) - top) / height);
    }
}
