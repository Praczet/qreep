import QtQuick

// Scenes draw on a fixed small stage and the panel scales them up. A Canvas
// scaled like that goes blurry, so this one paints at the final size and undoes
// the scale. Coordinates stay in stage units; begin() sets that up.
Canvas {
    id: rootHabloSceneCanvas

    required property QtObject st

    width: parent.width * st.sceneScale
    height: parent.height * st.sceneScale
    scale: 1 / st.sceneScale
    transformOrigin: Item.TopLeft

    function begin() {
        const context = getContext("2d");

        context.setTransform(st.sceneScale, 0, 0, st.sceneScale, 0, 0);
        context.clearRect(0, 0, parent.width, parent.height);
        return context;
    }
}
