import QtQuick

// The geometry of Expose, without Quickshell, so tests/tst_expose_map.qml can load it.
QtObject {
    id: rootExposeMap

    // Fits screens with these aspect ratios (width / height) into an area, as big as they
    // go, all equally high, in as many rows as that takes. labelHeight is kept free above
    // each row. Returns one { x, y, width, height } per aspect.
    function pack(aspects, width, height, gap, labelHeight, maxHeight) {
        let best = null;

        for (let count = 1; count <= aspects.length; count++) {
            const rows = split(aspects, count);
            let size = Math.min(maxHeight, (height - gap * (count - 1)) / count - labelHeight);

            for (const row of rows)
                size = Math.min(size, (width - gap * (row.length - 1)) / row.reduce((sum, aspect) => sum + aspect, 0));
            if (!best || size > best.size)
                best = { size: size, rows: rows };
        }

        const result = [];

        if (!best || best.size <= 0)
            return result;

        let y = (height - best.rows.length * (best.size + labelHeight) - gap * (best.rows.length - 1)) / 2;

        for (const row of best.rows) {
            const rowWidth = row.reduce((sum, aspect) => sum + aspect * best.size, 0) + gap * (row.length - 1);
            let x = (width - rowWidth) / 2;

            for (const aspect of row) {
                result.push({ x: x, y: y + labelHeight, width: aspect * best.size, height: best.size });
                x += aspect * best.size + gap;
            }
            y += best.size + labelHeight + gap;
        }
        return result;
    }

    // Keeps the order; the first rows take the extra one.
    function split(items, count) {
        const rows = [];
        let from = 0;

        for (let index = 0; index < count; index++) {
            const size = Math.ceil((items.length - from) / (count - index));

            rows.push(items.slice(from, from + size));
            from += size;
        }
        return rows;
    }

    // Where a window goes in a screen drawn `scale` times its size. `outside` means you
    // could not see it on the real screen; it is drawn at the nearest edge instead.
    function place(client, screen, scale) {
        let x = client.at[0] - screen.x;
        let y = client.at[1] - screen.y;
        let width = Math.max(1, client.size[0]);
        const height = Math.max(1, client.size[1]);
        const seenWidth = Math.min(x + width, screen.width) - Math.max(x, 0);
        const seenHeight = Math.min(y + height, screen.height) - Math.max(y, 0);
        const outside = seenWidth < Math.min(60, width) || seenHeight < Math.min(60, height);

        if (outside) {
            x = Math.max(0, Math.min(x, screen.width - width));
            y = Math.max(0, Math.min(y, screen.height - height));
        }

        // Tabs of one group sit exactly on top of each other. Side by side, all can be seen.
        if (client.tabs > 1) {
            width = width / client.tabs;
            x += width * client.tab;
        }
        return { x: x * scale, y: y * scale, width: width * scale, height: height * scale, outside: outside };
    }

    // The next rect in a direction: near beats aligned, but aligned counts double.
    function nearest(rects, from, direction) {
        const start = rects[from];
        let best = -1;
        let bestDistance = Infinity;

        if (!start)
            return rects.length > 0 ? 0 : -1;

        const sideways = direction === "left" || direction === "right";
        const sign = direction === "left" || direction === "up" ? -1 : 1;

        for (let index = 0; index < rects.length; index++) {
            const dx = rects[index].x + rects[index].width / 2 - start.x - start.width / 2;
            const dy = rects[index].y + rects[index].height / 2 - start.y - start.height / 2;
            const ahead = (sideways ? dx : dy) * sign;
            const aside = Math.abs(sideways ? dy : dx);

            if (index === from || ahead < 1 || (sideways && aside > ahead * 2))
                continue;
            if (ahead + aside * 2 < bestDistance) {
                bestDistance = ahead + aside * 2;
                best = index;
            }
        }
        return best < 0 ? from : best;
    }
}
