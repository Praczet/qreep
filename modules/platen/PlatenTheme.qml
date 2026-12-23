import QtQuick

QtObject {
    id: rootPlatenTheme

    required property QtObject qreep

    // aged: old cream paper. bloom: the same paper tinted by the palette.
    // graphite, midnight, sepia: dark paper, pale ink.
    // "night" is what graphite was called before.
    property string paper: qreep.config.get("platen.paper", "") === "night" ? "graphite" : qreep.config.choice("platen.paper", "aged", papers)
    readonly property var papers: ["aged", "bloom", "graphite", "midnight", "sepia"]
    readonly property bool isDark: papers.indexOf(paper) > 1
    property bool lampOn: qreep.config.bool("platen.lamp", true)

    // The sheet. Fixed width: on an ultrawide, a share of the screen is a tablecloth.
    readonly property int paperWidth: qreep.config.int("platen.paperWidth", 900, 400, 2400)
    // Used where the template (templates/*.json) does not say otherwise.
    // From the top edge of the sheet to the first line, and from its sides to the text.
    readonly property int marginTop: qreep.config.int("platen.marginTop", 56, 0, 600)
    readonly property int marginLeft: qreep.config.int("platen.marginLeft", 104, 0, 400)
    readonly property int marginRight: qreep.config.int("platen.marginRight", 84, 0, 400)

    // The calendar page: a date printed in two inks above the text.
    // Book notes. Who writes the spoiler-free part: claude, codex, vibe or ollama, and which of
    // its models; no model means the tool's own choice for that provider.
    readonly property string bookAi: qreep.config.choice("platen.bookAi", "claude", ["claude", "codex", "vibe", "ollama"])
    readonly property string bookModel: String(qreep.config.get("platen.bookModel", ""))
    // What a new page starts with. Books.md in the graph lists "in-progress" as being read.
    readonly property string bookStatus: String(qreep.config.get("platen.bookStatus", "in-progress"))
    readonly property string bookMedium: String(qreep.config.get("platen.bookMedium", "Kindle"))
    // The bookshelf. Shift+Tab and Ctrl+G there change these.
    property string shelfOrder: qreep.config.choice("platen.shelfOrder", "lately read", ["lately read", "title", "author", "series", "rating"])
    property string shelfGroup: qreep.config.choice("platen.shelfGroup", "none", ["none", "date", "series", "author"])
    // The shelf on its own: a window, or a full-screen page. Ctrl+Enter there swaps them.
    readonly property string shelfMode: qreep.config.choice("platen.shelfMode", "window", ["window", "page"])
    // Groups as piles that open with Enter. Ctrl+S.
    property bool shelfStacks: qreep.config.bool("platen.shelfStacks", false)
    // Where the cards stand (F1, F7, Ctrl+/, drafts, book finder): beside the page, right or left.
    readonly property string browserSide: qreep.config.choice("platen.browserSide", "right", ["right", "left"])
    readonly property int cardGap: 40
    readonly property int thumbWidth: 300
    readonly property int thumbHeight: 226
    // The template of the journal page: calendar, month, or one of yours.
    readonly property string journalTemplate: String(qreep.config.get("platen.journalTemplate", "calendar"))
    property string calendarLanguage: qreep.config.choice("platen.calendarLanguage", "en", ["en", "pl", "fr"])
    readonly property string calendarLocale: ({ pl: "pl_PL", en: "en_GB", fr: "fr_FR" })[calendarLanguage]
    readonly property FontLoader calendarNumberFace: FontLoader {
        source: "fonts/AbrilFatface-Regular.ttf"
    }
    readonly property FontLoader calendarCapsFace: FontLoader {
        source: "fonts/BebasNeue-Regular.ttf"
    }
    readonly property string calendarNumberFamily: calendarNumberFace.name
    readonly property string calendarCapsFamily: calendarCapsFace.name
    readonly property color printColor: isDark ? "#e8dcc4" : "#211c1e"
    readonly property color printSpotColor: isDark ? "#d8452c" : "#c4361f"
    // The machine's questions in an interview. They must be readable outside the light too.
    readonly property color questionColor: isDark ? "#ff8f70" : printSpotColor
    // How far the colour pass missed the black one, in pixels.
    readonly property point misprint: Qt.point(4, -3)

    // From the bottom of the screen up to the line being typed. The paper moves, this does not.
    readonly property int bottomGap: qreep.config.int("platen.bottomGap", 64, 30, 1200)

    // TT2020 Style E, bundled (OFL, fonts/TT2020-LICENSE.txt). It carries several worn versions
    // of each letter and picks between them by context, so draw whole lines, not single letters.
    readonly property FontLoader typeface: FontLoader {
        source: "fonts/TT2020StyleE-Regular.ttf"
    }
    readonly property string fontFamily: typeface.name
    readonly property int fontPixelSize: 28
    readonly property int lineHeight: 40
    readonly property int feedDuration: 170
    readonly property int carriageDuration: 70
    // The page fading in and out, and the finished sheet leaving over the top.
    readonly property int fadeDuration: 160
    readonly property int ejectDuration: 320
    // "Saved to the journal", after the paper is gone.
    readonly property int announceDuration: 4000
    // Changing the sheet: the old one down into the machine, the new one up out of it.
    readonly property int sheetDownDuration: 220
    readonly property int sheetUpDuration: 340
    // A letter lands too big, too dark and a little fat, then settles. The paper stays still.
    readonly property bool strike: qreep.config.bool("platen.strike", true)
    readonly property int strikeDuration: 150
    readonly property real strikeScale: 0.17
    // How badly the machine is adjusted: pixels, degrees, and ink missing (0 to 1).
    readonly property real glyphShift: 0.8
    readonly property real glyphTilt: 1.1
    readonly property real inkWear: 0.22

    readonly property color agedColor: "#e8d9b8"
    // In full light. Outside the lamp they end near #302e2f, #242d3b and #312d27.
    readonly property var darkColors: ({ graphite: "#5a4e43", midnight: "#414c58", sepia: "#5e4b35" })
    readonly property color paperColor: isDark ? Qt.tint(darkColors[paper], alpha(qreep.primary, 0.08)) : paper === "bloom" ? Qt.tint(agedColor, alpha(qreep.primary, 0.3)) : agedColor
    readonly property color stainColor: paper === "midnight" ? "#10151c" : isDark ? "#1c1511" : "#8a5a26"
    readonly property color inkColor: isDark ? "#f6ead2" : "#1d1a20"
    readonly property color caretColor: isDark ? "#ffc777" : "#8c2f1d"

    // typewriter: a sound pack of wayvibes, and wayvibes is quiet meanwhile. wayvibes: only what
    // it plays anyway. off: neither, while you type on the paper.
    property string sound: qreep.config.choice("platen.sound", "typewriter", ["typewriter", "wayvibes", "off"])
    // A folder name in ~/.wayvibes/keyboard.
    readonly property string soundPack: String(qreep.config.get("platen.soundPack", "Lincoln Typewriter"))
    readonly property int soundVolume: qreep.config.int("platen.soundVolume", 60, 0, 100)

    // The machine below the line: card fingers, ribbon hooks, plate. 100 is the size a real one
    // has next to these letters.
    readonly property bool caret: qreep.config.bool("platen.caret", true)
    readonly property bool guide: qreep.config.bool("platen.guide", true)
    readonly property int guideOpacity: qreep.config.int("platen.guideOpacity", 100, 0, 100)
    readonly property int guideSize: qreep.config.int("platen.guideSize", 100, 50, 200)
    readonly property color guideColor: "#c3c6c8"

    readonly property color selectionColor: alpha(caretColor, 0.28)
    readonly property color messageColor: qreep.on_surface
    readonly property color messageErrorColor: qreep.error
    readonly property int messagePixelSize: 19
    readonly property color helpColor: alpha(Qt.color("#1f1a16"), 0.96)
    readonly property color helpLineColor: alpha(Qt.color("#e8d9b8"), 0.22)
    readonly property color helpKeyColor: "#f0dfb8"
    readonly property color helpTextColor: "#b9b0a0"
    // On printSpotColor.
    readonly property color onSpotColor: "#f0dfb8"

    // 0 factory fresh, 1 found in an attic.
    readonly property real age: 0.7
    readonly property real grain: 0.6

    // The lamp sits under the cursor and shines up the page.
    readonly property color lampColor: "#ffdca0"
    // The whole cone, in degrees, and how far up the page it gets before it is gone, in pixels.
    property int coneWidth: qreep.config.int("platen.coneWidth", 100, 10, 160)
    property int coneLength: qreep.config.int("platen.coneLength", 420, 80, 3000)
    // Lines lit from edge to edge, counted up from the one being typed. 0 leaves only the cone.
    property int litLines: qreep.config.int("platen.litLines", 2, 0, 40)
    readonly property int litLinesBrightness: qreep.config.int("platen.litLinesBrightness", 60, 0, 100)
    readonly property int lampDrop: 46
    readonly property real lampStrength: 1.0
    // How bright the paper is outside the cone, in percent. 100 is as bright as with the lamp off.
    property int unlitBrightness: qreep.config.int("platen.unlitBrightness", 56, 10, 100)
    // Dark paper has its own: what is a soft shadow on cream paper is black there.
    property int darkBrightness: qreep.config.int("platen.darkBrightness", 60, 10, 100)
    readonly property int shadeBrightness: isDark ? darkBrightness : unlitBrightness
    readonly property real lampAmbient: shadeBrightness / 100
    readonly property int lampFadeDuration: 350

    readonly property color scrimColor: alpha(Qt.darker(qreep.background, 1.6), 0.5)
    readonly property color scrimEdgeColor: alpha(Qt.darker(qreep.background, 2.2), 0.82)

    function alpha(base, value) {
        return Qt.rgba(base.r, base.g, base.b, value);
    }
}
