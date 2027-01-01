import "../../components"

// The keys of what is on the page: the list, a text to learn, or a file to read. The
// handler is in ByMyHeartBody; change both.
QyHelp {
    id: rootByMyHeartHelp

    // "list", "learn" or "read"
    property string page: "list"

    readonly property var pages: ({
            list: [
                [
                    {
                        rows: [
                            [["↑", "↓"], "choose"],
                            [["enter"], "open"],
                            [["esc"], "close"]
                        ]
                    }
                ]
            ],
            learn: [
                [
                    {
                        title: "Learn",
                        rows: [
                            [["1 – 6"], "how much is left; again: other words"],
                            [["enter"], "said it: show it, and go on"],
                            [["p"], "peek at the next word"],
                            [["backspace"], "one step back"],
                            [["l"], "you know it by heart, or not"]
                        ]
                    }
                ],
                [
                    {
                        title: "Listen",
                        rows: [
                            [["space"], "he reads, or stops"],
                            [["e"], "echo: he reads, you repeat"],
                            [["t"], "together, after a count-in"],
                            [["click"], "a word: its sound and meaning"]
                        ]
                    },
                    {
                        title: "Move",
                        rows: [
                            [["↑", "↓"], "passage"],
                            [["esc"], "back, one thing at a time"]
                        ]
                    }
                ]
            ],
            read: [
                [
                    {
                        rows: [
                            [["↑", "↓"], "passage, or turn the wheel"],
                            [["t"], "the headings, as one line; enter goes there"],
                            [["space"], "he reads this passage, or stops"],
                            [["click"], "a word, to see what it means"],
                            [["i"], "choose a picture or a diagram; enter opens it"],
                            [["m"], "as a mind map, from here"],
                            [["ctrl", "o"], "open it with something else"],
                            [["esc"], "close"]
                        ]
                    }
                ]
            ]
        })

    title: ({ list: "By my heart", learn: "Learning a text", read: "Reading a file" })[page]
    columns: pages[page]
}
