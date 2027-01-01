"""A Markdown file as passages for the drum. pandoc does the reading, this does the cutting.

A passage is what fits in front of you at once, about a dozen rows. It is made of steps, as
in a learned text, and a step can also say:
  kind    "heading", "item", "code" (one line, kept as it is) or "table" (one row)
  level   of a heading, or how deep a list item sits
  start   it begins a new block
  styles  one mark for each word: b(old), i(talic), c(ode), l(ink) or nothing
  state   of a task, on all its steps: "todo", "doing", "done" or "canceled"
  silent  nothing the lector should read
  pictures  the ones that stand after this block, see tools/common/pictures.py
  diagram  on the first line of a `bymysoul` block: what it draws, see tools/bymysoul/bymysoul
  html    the line in quiet colours, when the code block names its language
  cells   of a table row: small HTML, escaped, with <b> <i> <c> code and <l> link
  columns of the whole table, on every row: [{"letters", "word", "align"}], the longest cell, the
          longest word, and "", "right" or "center"
  head    the row that names the columns
"""

import html
import itertools
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.path += [str(Path(__file__).resolve().parents[1] / folder) for folder in ("common", "bymysoul")]
import codecolour  # noqa: E402
import logseq  # noqa: E402
import pictures  # noqa: E402
import soul_diagram  # noqa: E402

ROWS = 12
# Code is easier to read whole, so it may run over, and no piece of it is a line or two.
CODE_ROWS = 18
CODE_ROW = 0.6
CODE_LEAST = 4
TABLE_LETTERS = 90
ROW_LETTERS = 88
CODE_LETTERS = 108
DOTS = 24


def page(source, sentences, folder=".", name="", diary=False):
    """{"title", "passages", "sections"}; `sentences` cuts a paragraph into steps, and
    pictures are looked for from `folder`. `name` is the file's. A `diary` has its day for a
    title, and its top bullets are paragraphs: Logseq puts one in front of everything."""
    if not shutil.which("pandoc"):
        raise RuntimeError("pandoc is not installed, and it does the reading. Install it: sudo pacman -S pandoc-cli")
    source, title = logseq.prepare(pictures.prepare(source.replace("\r\n", "\n")))
    tree = json.loads(pandoc(["-f", "gfm", "-t", "json"], source))
    blocks = []
    collect(tree["blocks"], blocks, tree | {"folder": folder}, 0)
    codes = [block for block in blocks if block["kind"] == "code"]
    found = codecolour.colour([block["code"] for block in codes], tree["pandoc-api-version"],
                              lambda text, before, after: pandoc(["-f", before, "-t", after], text))
    for block, parts in zip(codes, found):
        block["lines"] = codecolour.lines(parts, CODE_LETTERS)
    if diary:
        for block in blocks:
            if block["kind"] == "item" and block["level"] == 0 and block["words"][0] == ("•", ""):
                block |= {"kind": "", "words": block["words"][1:]}
    elif blocks and blocks[0]["kind"] == "heading" and blocks[0]["level"] == 1:
        first = blocks.pop(0)
        title = " ".join(word for word, _ in first["words"])
        # The title does not lie on the drum, so its pictures go to what follows it.
        if first["pictures"] and not blocks:
            blocks.append({"kind": "", "level": 0, "words": [(pictures.name(first["pictures"][0]), "i")], "pictures": []})
        if blocks:
            blocks[0]["pictures"] = first["pictures"] + blocks[0]["pictures"]
    # A diagram is called after the heading it stands under.
    above = title
    for block in blocks:
        if block["kind"] == "heading":
            above = " ".join(word for word, _ in block["words"])
        elif block.get("diagram"):
            block["diagram"]["title"] = above or Path(name).stem
    return {"title": title} | cut(blocks, sentences)


def pandoc(options, source):
    done = subprocess.run(["pandoc", *options], input=source, capture_output=True, text=True, timeout=20)
    if done.returncode != 0:
        raise RuntimeError("pandoc could not read it: " + done.stderr.strip())
    return done.stdout


def collect(nodes, blocks, tree, depth):
    """The tree flattened to {"kind", "level", "words"}, {"kind": "code", "lines"} and {"kind":
    "table", "rows", "columns"}, all with their "pictures"."""
    for node in nodes:
        kind, body = node["t"], node.get("c")
        if kind in ("Para", "Plain"):
            prose(blocks, "", 0, body, tree["folder"])
        elif kind == "Header":
            prose(blocks, "heading", body[0], body[2], tree["folder"])
        elif kind == "CodeBlock":
            code(blocks, body[1], (body[0][1] or [""])[0].lower())
        elif kind in ("BulletList", "OrderedList"):
            first = body[0][0] if kind == "OrderedList" else 0
            for number, item in enumerate(body[1] if kind == "OrderedList" else body):
                before = len(blocks)
                collect(item, blocks, tree, depth + 1)
                if len(blocks) > before and blocks[before]["kind"] == "":
                    mark = f"{first + number}." if kind == "OrderedList" else "•"
                    said = blocks[before]["words"]
                    state = "" if said[0][1] else logseq.state(said[0][0], said[1:])
                    if state:
                        # The page draws a ring there.
                        mark, said = "☐", said[1:]
                    blocks[before] |= {"kind": "item", "level": depth, "state": state, "words": [(mark, "")] + said}
        elif kind == "BlockQuote":
            collect(body, blocks, tree, depth)
        elif kind in ("Div", "Figure"):
            collect(body[-1], blocks, tree, depth)
        elif kind == "Table":
            table(blocks, body)


def prose(blocks, kind, level, inlines, folder):
    seen, rest = pictures.take(inlines, folder)
    found = words(rest)
    # Alone they belong to what stands before them, and to their own name when nothing does, or
    # when a diagram has that round place already.
    if seen and not found and blocks and kind != "heading" and not blocks[-1].get("diagram"):
        blocks[-1]["pictures"] += seen
        return
    if seen and not found:
        found = [(word, "i") for word in pictures.name(seen[0]).split()]
    if found:
        blocks.append({"kind": kind, "level": level, "words": found, "pictures": seen})


def code(blocks, text, language=""):
    text = text.expandtabs(4).strip("\n")
    blocks.append({"kind": "code", "level": 0, "code": (language, text), "pictures": []})
    if language == "bymysoul":
        diagram = soul_diagram.diagram(text)
        if diagram["nodes"]:
            blocks[-1]["diagram"] = diagram


def table(blocks, body):
    """A row is its cells; the page finds out how wide the columns are."""
    rows = []
    for head, part in [(True, body[3][1])] + [(False, lines) for group in body[4] for lines in group[2:]] + [(False, body[5][1])]:
        for row in part:
            cells = [[word for block in cell[4] if block["t"] in ("Para", "Plain") for word in words(block["c"])] for cell in row[1]]
            if any(cells):
                rows.append((head, cells))
    if not rows:
        return
    aligns = {"AlignRight": "right", "AlignCenter": "center"}
    columns = []
    for at, (align, _) in enumerate(body[2]):
        column = [cells[at] for _, cells in rows if at < len(cells)]
        columns.append({"letters": max((len(plain(cell)) for cell in column), default=0),
                        "word": max((len(word) for cell in column for word, _ in cell), default=0),
                        "align": aligns.get(align["t"], "")})
    blocks.append({"kind": "table", "level": 0, "rows": rows, "columns": columns, "pictures": []})


def plain(cell):
    return " ".join(word for word, _ in cell)


def small(cell):
    runs = [(style, html.escape(" ".join(word for word, _ in run))) for style, run in itertools.groupby(cell, key=lambda one: one[1])]
    return " ".join(f"<{style}>{said}</{style}>" if style else said for style, said in runs)


def solid(block):
    """[(step, how many rows it takes)] for what stays as it is: code, and a table."""
    found = []
    if block["kind"] == "code":
        for line, coloured in block["lines"]:
            step = {"text": line, "kind": "code"}
            if re.search("<[kqnr]>", coloured):
                step["html"] = coloured
            found.append((step, CODE_ROW))
    else:
        for head, cells in block["rows"]:
            said = [plain(cell) for cell in cells]
            # The same words as on bymymind's map, so `m` finds the row again.
            step = {"text": said[0] + "  " + " · ".join(said[1:]), "kind": "table", "cells": [small(cell) for cell in cells], "columns": block["columns"]}
            if head:
                step["head"] = True
            found.append((step, 0.3 + 0.7 * max(1, -(-len(step["text"]) // TABLE_LETTERS))))
    for number, (step, _) in enumerate(found):
        step |= {"start": number == 0, "silent": True}
    for one in ("pictures", "diagram"):
        if block.get(one):
            found[0][0][one] = block[one]
    return found


def words(inlines):
    """[(word, style)]. "(**so**)," is one word although it is three pieces."""
    pieces = []

    def walk(nodes, style):
        for node in nodes:
            kind, body = node["t"], node.get("c")
            if kind == "Str":
                pieces.append((body, style))
            elif kind in ("Space", "SoftBreak", "LineBreak"):
                pieces.append((" ", ""))
            elif kind in ("Code", "Math"):
                pieces.append((body[1], "c"))
            elif kind == "Strong":
                walk(body, "b")
            elif kind == "Link":
                walk(body[1], "l")
            elif kind == "Image":
                walk(body[1], "i")
            elif kind in ("Emph", "Underline"):
                walk(body, style or "i")
            elif kind in ("Strikeout", "Superscript", "Subscript", "SmallCaps"):
                walk(body, style)
            elif kind in ("Span", "Quoted", "Cite"):
                walk(body[1], style)

    walk(inlines, "")
    found = []
    open_word = False
    for text, style in pieces:
        for part in re.findall(r"\s+|\S+", text):
            if part.isspace():
                open_word = False
            elif open_word:
                found[-1] = (found[-1][0] + part, found[-1][1] or style)
            else:
                found.append((part, style))
                open_word = True
    return found


def cut(blocks, sentences):
    passages, sections = [], []
    steps, rows = [], 0

    def close():
        nonlocal steps, rows
        # A heading belongs to what follows it.
        carry = []
        while steps and steps[-1].get("kind") == "heading":
            carry.insert(0, steps.pop())
        if steps:
            passages.append(steps)
        steps, rows = carry, 2 * len(carry)

    def put(step, cost, stay=False):
        nonlocal rows
        if steps and rows + cost > ROWS and not stay:
            close()
        steps.append(step)
        rows += cost

    for block in blocks:
        if block["kind"] in ("code", "table"):
            parts = solid(block)
            size = sum(cost for _, cost in parts)
            if rows + size > ROWS + 2 and size + 2 <= CODE_ROWS:
                close()
            whole = rows + size <= CODE_ROWS
            for number, (step, cost) in enumerate(parts):
                put(step, cost, whole and number > 0 or number > len(parts) - CODE_LEAST)
            continue
        if block["kind"] == "heading" and (block["level"] <= 2 or rows > ROWS / 2):
            if any(step.get("kind") != "heading" for step in steps):
                close()
            if block["level"] <= 2 and len(passages) not in sections:
                sections.append(len(passages))
        marks = [style for _, style in block["words"]]
        text = " ".join(word for word, _ in block["words"])
        parts = [text] if block["kind"] == "heading" else sentences(text)
        # A block that fits on one passage is not cut in two.
        whole = len(text) / ROW_LETTERS + 0.6
        if steps and rows + whole > ROWS and whole < ROWS * 0.7:
            close()
        for number, part in enumerate(parts):
            size = len(part.split())
            step = {"text": part, "kind": block["kind"], "level": block["level"], "start": number == 0}
            if block.get("state"):
                step["state"] = block["state"]
            if any(marks[:size]):
                step["styles"] = marks[:size]
            if number == 0 and block["pictures"]:
                step["pictures"] = block["pictures"]
            if not any(letter.isalpha() for letter in part):
                step["silent"] = True
            marks = marks[size:]
            put(step, 2 if block["kind"] == "heading" else len(part) / ROW_LETTERS + (0.6 if number == 0 else 0))
    close()
    if steps:
        passages.append(steps)
    every = -(-len(sections) // DOTS) or 1
    return {"passages": passages, "sections": sections[::every]}
