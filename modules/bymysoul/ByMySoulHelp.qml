import "../../components"

// The keys of the page. The handler is in ByMySoulBody; change both.
QyHelp {
    title: "Looking at a diagram"
    columns: [
        [
            {
                title: "Walk",
                rows: [
                    [["←", "↑", "↓", "→"], "from element to element, or h j k l"],
                    [["f"], "the whole diagram"],
                    [["tab"], "the next diagram of the file; shift goes back"],
                    [["t"], "all of them, as one diagram; enter goes there"],
                    [["drag"], "move it"],
                    [["wheel"], "nearer, or farther"]
                ]
            }
        ],
        [
            {
                title: "The file",
                rows: [
                    [["c"], "the code beside the diagram, or not"],
                    [["e"], "edit it in nvim, at this diagram"],
                    [["m"], "the whole file as a map"],
                    [["esc"], "close"]
                ]
            }
        ]
    ]
}
