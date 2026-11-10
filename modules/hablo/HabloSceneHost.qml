import QtQuick
import "scenes" as Scenes

// The punishment, whichever one was drawn. Games only say "miss 3 of 10" and how
// the round ended; the scene files never find out what game they are in.
Item {
    id: rootHabloSceneHost

    required property QtObject st
    required property string scene
    required property int stage
    required property int total
    required property bool lost
    required property bool won

    width: st.sceneWidth * st.sceneScale
    height: st.sceneHeight * st.sceneScale

    Component {
        id: ufoScene

        Scenes.HabloSceneUfo {
            st: rootHabloSceneHost.st
            stage: rootHabloSceneHost.stage
            total: rootHabloSceneHost.total
            lost: rootHabloSceneHost.lost
            won: rootHabloSceneHost.won
        }
    }

    Component {
        id: gallowsScene

        Scenes.HabloSceneGallows {
            st: rootHabloSceneHost.st
            stage: rootHabloSceneHost.stage
            total: rootHabloSceneHost.total
            lost: rootHabloSceneHost.lost
            won: rootHabloSceneHost.won
        }
    }

    Component {
        id: stationScene

        Scenes.HabloSceneStation {
            st: rootHabloSceneHost.st
            stage: rootHabloSceneHost.stage
            total: rootHabloSceneHost.total
            lost: rootHabloSceneHost.lost
            won: rootHabloSceneHost.won
        }
    }

    Component {
        id: doorScene

        Scenes.HabloSceneDoor {
            st: rootHabloSceneHost.st
            stage: rootHabloSceneHost.stage
            total: rootHabloSceneHost.total
            lost: rootHabloSceneHost.lost
            won: rootHabloSceneHost.won
        }
    }

    Component {
        id: sharkScene

        Scenes.HabloSceneShark {
            st: rootHabloSceneHost.st
            stage: rootHabloSceneHost.stage
            total: rootHabloSceneHost.total
            lost: rootHabloSceneHost.lost
            won: rootHabloSceneHost.won
        }
    }

    Loader {
        width: rootHabloSceneHost.st.sceneWidth
        height: rootHabloSceneHost.st.sceneHeight
        scale: rootHabloSceneHost.st.sceneScale
        transformOrigin: Item.TopLeft
        sourceComponent: ({
                ufo: ufoScene,
                gallows: gallowsScene,
                station: stationScene,
                door: doorScene,
                shark: sharkScene
            })[rootHabloSceneHost.scene] || ufoScene
    }
}
