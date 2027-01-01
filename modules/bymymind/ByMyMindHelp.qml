import "../../components"

// The keys of the map. The handler is in ByMyMindBody; change both.
QyHelp {
    title: "Walking a map"
    columns: [
        [
            {
                title: "Walk",
                rows: [
                    [["←", "↑", "↓", "→"], "along the branches, or h j k l"],
                    [["tab"], "the next topic of the file; shift goes back"],
                    [["t"], "only the headings; enter goes there, t goes back"],
                    [[":"], "numbers on everything; 1.2 goes there, 1. opens it"],
                    [["enter"], "open a branch, or fold it"],
                    [["a"], "open everything, or only the topics"],
                    [["g"], "the other end of a dotted line, and back"],
                    [["backspace"], "the map you came from"]
                ]
            },
            {
                title: "See",
                rows: [
                    [["z"], "zen: only this branch"],
                    [["f"], "the whole map"],
                    [["o"], "number the topics, or not"],
                    [["drag"], "move the map"],
                    [["wheel"], "nearer, or farther"],
                    [["i"], "the picture or the diagram of this node, big; enter too"]
                ]
            }
        ],
        [
            {
                title: "Search",
                rows: [
                    [["/"], "find while you type"],
                    [["↑", "↓"], "from hit to hit while typing"],
                    [["enter"], "stay at this one"],
                    [["n", "N"], "the next one, the one before"],
                    [["esc"], "take the marks away"]
                ]
            },
            {
                title: "The file",
                rows: [
                    [["m"], "read it from here"],
                    [["e"], "edit it in nvim"],
                    [["ctrl", "o"], "open it with something else"],
                    [["esc"], "close"]
                ]
            }
        ]
    ]
}
