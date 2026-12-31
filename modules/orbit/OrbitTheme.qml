import QtQuick
import Quickshell

QtObject {
    id: rootOrbitTheme

    required property QtObject qreep

    readonly property string configDir: Quickshell.env("HOME") + "/.config/qreep/orbit"

    // Icons for the actions a `doc` node borrows from KIP, by action id.
    readonly property var docActionIcons: ({
            "default": "nvim",
            "vivify": "text-markdown",
            "bymyheart": "~/.config/quickshell/qreep/assets/orbit/qreep_bymyheart_icon.svg",
            "bymymind": "~/.config/quickshell/qreep/assets/orbit/qreep_bymymind_icon.svg",
            "folder": "folder",
            "terminal": "utilities-terminal",
            "thunar": "org.xfce.thunar",
            "copy-path": "edit-copy"
        })

    readonly property int centerSize: 112
    readonly property int nodeSize: 76
    readonly property int minNodeSize: 40
    readonly property int ringRadius: 220
    // Clear space kept between neighbours on the ring.
    readonly property int nodeGap: 18
    readonly property int screenMargin: 48
    readonly property real iconRatio: 0.56
    // Written by scripts/qreep-recolor-icons from the qreep-icons Bloom target.
    readonly property string themedIconDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/qreep/orbit-icons"
    // For `iconFill` nodes: the icon, clipped round, is the planet. Stops just
    // short of the edge so the node's border still shows.
    readonly property real iconFillRatio: 0.96
    readonly property real textRatio: 0.34
    readonly property int selectedBorderWidth: 2
    // Caption under the centre: selected node's name, then what it does.
    readonly property int captionOffset: 12
    readonly property int captionWidth: 240
    readonly property int captionPadding: 6
    readonly property int captionPixelSize: 15
    readonly property int detailPixelSize: 11
    readonly property int hintPixelSize: 11
    // The name next to each ring node, on its outer side, so the ring is
    // readable without selecting everything in turn.
    readonly property bool showNodeNames: true
    readonly property int nameMaxWidth: 150
    readonly property int namePixelSize: 12
    readonly property int nameGap: 6
    readonly property int hintSize: 20
    readonly property int borderWidth: 1
    // itemsFrom: how long a command gets before its node shows an error.
    // Orbit draws nothing until every lookup answers, so keep this short.
    readonly property int feedTimeout: 2000
    // A node marked "active": true gets a halo this far outside its circle.
    readonly property int activeRingWidth: 2
    readonly property int activeRingGap: 5
    // F1 panel, to the right of the ring; orbitGap leaves room for node names.
    readonly property int debugWidth: 380
    readonly property int debugOrbitGap: 130
    readonly property int debugPadding: 14
    readonly property int debugRadius: 12
    readonly property int debugPixelSize: 12
    readonly property string debugFontFamily: qreep.iconFontFamily
    readonly property int animationDuration: 160
    // The way back: nearest parent first, each one smaller and fainter, curling
    // around the centre inside the ring and away from the caption. Angles are
    // degrees clockwise from three o'clock. One entry per parent shown.
    readonly property var parentSlots: [
        { angle: 150, radius: 120, size: 46, opacity: 0.2 },
        { angle: 170, radius: 140, size: 34, opacity: 0.16 },
        { angle: 187, radius: 154, size: 24, opacity: 0.13 },
        { angle: 200, radius: 164, size: 16, opacity: 0.1 }
    ]
    // The line from every visible node to its parent.
    readonly property int linkWidth: 1
    readonly property real linkOpacity: 0.35
    // Parents are faint, so their lines need a boost to be seen at all.
    readonly property real parentLinkBoost: 3
    // Going inside a node: it travels to the middle while its siblings shrink
    // into the parent. After bloomDelay its children grow out, one by one.
    readonly property int moveDuration: 340
    readonly property int shrinkDuration: 220
    readonly property int growDuration: 380
    readonly property int bloomDelay: 200
    readonly property int staggerDelay: 28
    readonly property int maxStagger: 160
    readonly property real growOvershoot: 1.5
    // The ring turning slowly around the centre, clockwise. Labels stay upright,
    // and keys and Tab order do not care where a node has drifted to.
    readonly property bool ringRotationEnabled: true
    readonly property int ringRotationSeconds: 120
    readonly property real selectedScale: 1.35
    readonly property int selectDuration: 150
    // A ring node that has items: a smaller circle peeking out from behind it.
    // Size and offset are fractions of the node's diameter and radius.
    readonly property real itemsMarkerSize: 0.5
    readonly property real itemsMarkerOffset: 0.7
    readonly property real itemsMarkerOpacity: 0.2
    // The open circle around the selected node. It grows out from behind the
    // node when selected and shrinks back behind it when not.
    readonly property real selectionRingScale: 1.25
    readonly property real selectionRingWidth: 2.5
    readonly property int selectionRingDuration: 240
    readonly property real selectionRingOvershoot: 1.8
    // Replaces that circle while on: a ring leaves the selected node, thinning
    // and fading as it grows, until it is gone and the next one sets off.
    // Scale is the final size against the node; count is rings in flight.
    readonly property bool selectionRippleEnabled: true
    readonly property real selectionRippleSeconds: 1.8
    readonly property int selectionRippleCount: 1
    readonly property real selectionRippleScale: 1.6
    readonly property real selectionRippleStartWidth: 4
    readonly property real selectionRippleEndWidth: 0.5
    readonly property real selectionRippleStartOpacity: 0.9
    readonly property real dimmedOpacity: 0.25

    readonly property color overlayColor: withAlpha(qreep.background, 0.45)
    readonly property color centerColor: qreep.primaryContainer
    readonly property color centerTextColor: qreep.on_primary_container
    readonly property color nodeColor: withAlpha(qreep.surfaceContainerHigh, 0.92)
    readonly property color nodeBorderColor: qreep.outline
    readonly property color selectedColor: qreep.primary
    // The letters to type, marked in a planet's name. Solid: StyledText takes no alpha.
    readonly property color keyMarkColor: qreep.tertiary
    readonly property color selectedTextColor: qreep.on_primary
    readonly property color textColor: qreep.on_surface
    readonly property color detailColor: qreep.on_surface_variant
    readonly property color hintColor: withAlpha(qreep.surfaceContainerHighest, 0.95)
    readonly property color debugColor: withAlpha(qreep.surfaceContainer, 0.92)
    readonly property color captionColor: withAlpha(qreep.background, 0.7)
    readonly property color errorColor: qreep.error
    readonly property color activeColor: qreep.tertiary

    // The sky: stars, two slow clouds, a sun with a corona, orbits instead of spokes.
    readonly property int starCount: 330
    readonly property int twinkleSeconds: 5
    readonly property int nebulaSeconds: 90
    readonly property color nebulaColor: withAlpha(qreep.primary, 0.16)
    readonly property color nebulaSecondColor: withAlpha(qreep.tertiary, 0.13)
    readonly property color starColor: qreep.on_surface
    readonly property real coronaScale: 2.6
    readonly property int coronaSeconds: 4
    readonly property color coronaColor: withAlpha(qreep.primary, 0.32)
    // Planets sit a little in or out of the ring, by the golden angle, and differ a little in size.
    readonly property real orbitJitter: 0.07
    readonly property real planetSizeJitter: 0.08
    readonly property color orbitLineColor: withAlpha(qreep.on_surface, 0.12)
    readonly property color orbitBandColor: withAlpha(qreep.on_surface, 0.035)
    readonly property color beamColor: withAlpha(qreep.primary, 0.55)
    readonly property real beamWidth: 3
    // The beam is a rope: its tip hangs on a loose spring (stiffer is faster, less
    // friction wobbles longer), its base at the sun on a stiff, calm one, so the base
    // turns first and the beam bends until the tip catches up.
    readonly property real beamStiffness: 170
    readonly property real beamFriction: 10
    readonly property real beamBaseStiffness: 700
    readonly property real beamBaseFriction: 50
    // How far along the beam it keeps the base's direction before bending to the tip.
    readonly property real beamBend: 0.55
    // The string through the planets: 1 bends round like an orbit, 0 is straight lines.
    readonly property real stringTension: 0.9
    readonly property real stringBandWidth: 26
    readonly property real floatAmplitude: 4
    readonly property real floatSeconds: 5.5
    // On arrival the ring sweeps this far round while the planets grow out of the sun.
    readonly property real spiralAngle: 70
    readonly property int spiralDuration: 900
    readonly property color planetGlowColor: withAlpha(qreep.primary, 0.35)
    // Planets that do not match the typed letters shrink out of the way.
    readonly property real dimmedScale: 0.55
    // Filtering and making room are slow and smooth; the selection itself pops.
    readonly property int focusDuration: 420
    // Neighbours of the selected planet slide this much further than it needs.
    readonly property real makeRoomBoost: 1.5

    function withAlpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
}
