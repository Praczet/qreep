import QtQuick

// A click, or something taken along: the mouse has to go a little way before it is a drag.
MouseArea {
    id: rootQookbookDrag

    property point from
    property bool dragging: false

    signal tapped(real x, real y)
    // Where it was pressed, and then where it is.
    signal taken(real x, real y)
    signal movedTo(real x, real y)
    // Not `done`: the system broke it off, and nothing may come of it.
    signal letGo(bool done)

    preventStealing: true
    cursorShape: dragging ? Qt.ClosedHandCursor : Qt.ArrowCursor

    onPressed: mouse => {
        from = Qt.point(mouse.x, mouse.y);
        dragging = false;
    }
    onPositionChanged: mouse => {
        if (!dragging && Math.hypot(mouse.x - from.x, mouse.y - from.y) > 8) {
            dragging = true;
            taken(from.x, from.y);
        }
        if (dragging)
            movedTo(mouse.x, mouse.y);
    }
    onReleased: mouse => {
        if (dragging)
            letGo(true);
        else if (containsMouse)
            tapped(mouse.x, mouse.y);
        dragging = false;
    }
    onCanceled: {
        if (dragging)
            letGo(false);
        dragging = false;
    }
}
