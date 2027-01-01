"""Reads the text of one diagram. What it means is in modules/bymysoul/README.md.

read() gives {"nodes", "edges", "lanes", "grid", "moves", "problems"}. Nothing here knows
where anything goes: that is soul_places.py.
"""

import re
import sys
from pathlib import Path

sys.path.append(str(Path(__file__).resolve().parents[1] / "common"))
import colours  # noqa: E402

LOOKS = ("bare", "strong", "star")
SHAPES = ("file", "data")
OPTIONS = LOOKS + SHAPES + colours.NAMES
CLOSES = {"[": "]", "(": ")", "{": "}"}
# What an arrow may say between its dashes. A hyphen inside a word is part of the word.
SAYS = r"((?:[^-~<>\[\](){}|]|(?<=\w)-(?=\w))+?)"
ARROW = re.compile(rf"(?P<then>-{{1,3}}>|-{{1,2}}{SAYS}-{{1,2}}>)|~>|~{SAYS}~>")
MOVE = re.compile(r"(.+?):\s*\{?\s*(above|below|left of|right of)\s+(.+?)\s*\}?$")


def read(text):
    return Reader(text).found


class Reader:
    def __init__(self, text):
        self.nodes = {}
        self.edges = []
        self.lanes = []
        self.grid = []
        self.moves = []
        self.problems = []
        # The words of an element to its name, so the same words are the same element.
        self.names = {}
        self.lane = -1
        self.read(text.split("\n"))
        for node in self.nodes.values():
            node.pop("defined")
        self.found = {"nodes": self.nodes, "edges": self.edges, "lanes": self.lanes, "grid": self.grid, "moves": self.moves,
                      "problems": self.problems}

    def read(self, lines):
        part, chains = "", []
        for number, line in enumerate(lines):
            line = line.strip()
            if line.rstrip(":") in ("place", "style"):
                part = line.rstrip(":")
                if part == "style":
                    self.problems.append("The “style” part is not here yet, so it does nothing. Until then: name[bare, strong, red]: [words].")
            elif not line:
                part = "" if part != "place" or self.grid or self.moves else part
            elif line.startswith(("#", "%%")) or part == "style":
                continue
            elif part == "place":
                move = MOVE.match(line)
                if move:
                    self.moves.append((move[1].strip(), move[2], move[3]))
                else:
                    self.grid.append(line.split())
            elif re.match(r"lane\s+\S", line):
                self.add_lane(line.split()[1:])
            elif (move := MOVE.fullmatch(line)) and "{" in line:
                self.moves.append((move[1].strip(), move[2], move[3]))
            else:
                items, arrows = self.split(line)
                chains.append((number, self.lane, items, arrows))
        # Names first: an arrow may use one that is explained further down.
        for number, lane, items, _ in chains:
            for item in items:
                if item["name"] and item["text"]:
                    self.define(item, number, lane)
        for number, lane, items, arrows in chains:
            self.chain(number, lane, items, arrows)
        # The order of the file, not of the two rounds above.
        self.nodes = dict(sorted(self.nodes.items(), key=lambda one: one[1]["line"]))

    def add_lane(self, words):
        colour = words.pop() if len(words) > 1 and words[-1] in colours.NAMES else ""
        name = " ".join(words)
        known = [lane["name"] for lane in self.lanes]
        if name not in known:
            self.lanes.append({"name": name, "colour": colour})
            known.append(name)
        self.lane = known.index(name)

    def split(self, line):
        """The elements of a line, and the arrows between them."""
        items, arrows, start, at = [], [], 0, 0
        while at < len(line):
            if line[at] in CLOSES:
                at = self.closing(line, at)
                continue
            arrow = ARROW.match(line, at) if line[at] in "-~" else None
            # re-heat is a word, not the start of an arrow.
            if arrow and (arrow[0] in ("->", "-->", "--->", "~>") or at == 0 or not line[at - 1].isalnum()):
                items.append(line[start:at])
                arrows.append({"while": not arrow["then"], "say": next((said.strip() for said in arrow.groups()[1:] if said), "")})
                start = at = arrow.end()
                continue
            at += 1
        items.append(line[start:])
        if arrows:
            items[-1], said = self.note(items[-1].strip())
            arrows[-1]["say"] = said or arrows[-1]["say"]
        return [self.item(item.strip()) for item in items], arrows

    def closing(self, line, at):
        """Just after the bracket that closes the one at `at`."""
        open_, close, depth = line[at], CLOSES[line[at]], 0
        for place in range(at, len(line)):
            depth += (line[place] == open_) - (line[place] == close)
            if depth == 0:
                return place + 1
        self.problems.append(f"A “{open_}” has no “{close}” in: {line}")
        return len(line)

    def note(self, item):
        """`form : try again`, and `form: try again`: what the arrow says, when no element follows the colon."""
        found = re.match(r"(.*?\S)\s*:\s+([^\[({].*)$", item)
        if found and not re.search(r"[\[({][^\])}]*$", found[1]):
            return found[1], found[2]
        return item, ""

    def item(self, words):
        """{"name", "options", "shape", "text", "time"}. Without text it is only a name."""
        name, options = "", []
        named = re.match(r"(\w[\w-]*)(?:\[([^\]]*)\])?:\s*(.*)$", words)
        # As in Mermaid: name[words]. With only options between the brackets it is name[options].
        short = None if named else re.fullmatch(r"(\w[\w-]*)([\[({].*[\])}])", words)
        if named:
            name, options, words = named[1], re.split(r"[\s,]+", (named[2] or "").strip()), named[3]
        elif short:
            name, words = short[1], short[2]
            inside = re.split(r"[\s,]+", words[1:-1].strip())
            if words[0] == "[" and all(one in OPTIONS for one in inside):
                options, words = inside, ""
        options = [one for one in options if one]
        for one in options:
            if one not in OPTIONS:
                self.problems.append(f"“{one}” at “{name}” is not an option, so it does nothing. The options are: {', '.join(OPTIONS)}.")
        shape, text, time = self.element(words)
        return {"name": name, "options": [one for one in options if one in OPTIONS], "shape": shape, "text": text, "time": time}

    def element(self, words):
        outside = re.fullmatch(r"([\[({].*[\])}])\s*\|\s*([^\[\](){}]+)", words)
        words, time = (outside[1], outside[2]) if outside else (words, "")
        shape = ""
        for start, end, kind in (("[(", ")]", "data"), ("[", "]", "step"), ("(", ")", "end"), ("{", "}", "question")):
            if len(words) >= len(start + end) and words.startswith(start) and words.endswith(end):
                shape, words = kind, words[len(start):-len(end)]
                break
        if not time and "|" in words:
            words, _, time = words.rpartition("|")
        return shape, " ".join(words.split()), time.strip()

    def define(self, item, number, lane):
        known = self.nodes.get(item["name"])
        if known and known["text"] != item["text"]:
            self.problems.append(f"“{item['name']}” is “{known['text']}” already, so “{item['text']}” is left out. Give it another name.")
            return
        if not known:
            self.add(item["name"], item, number, lane)
            self.names.setdefault(item["text"], item["name"])

    def add(self, key, item, number, lane):
        looks = item["options"]
        self.nodes[key] = {
            "text": item["text"] or key,
            "shape": next((one for one in looks if one in SHAPES), item["shape"] or "step"),
            "time": item["time"], "lane": lane, "line": number,
            "colour": next((one for one in looks if one in colours.NAMES), ""),
            "bare": "bare" in looks, "strong": "strong" in looks or "star" in looks,
            "defined": bool(item["shape"] or item["name"]),
        }

    def chain(self, number, lane, items, arrows):
        keys = []
        for item in items:
            if not item["text"] and not item["name"]:
                if arrows:
                    self.problems.append(f"An arrow in line {number + 1} leads nowhere, so it is left out.")
                keys.append(None)
                continue
            key = item["name"] or (item["text"] if item["text"] in self.nodes else self.names.get(item["text"], item["text"]))
            if key not in self.nodes:
                # Written straight into an arrow: it stands where the one before it stands.
                before = next((self.nodes[one]["lane"] for one in reversed(keys) if one), lane)
                self.add(key, item, number, before if self.lanes else -1)
                self.names.setdefault(item["text"] or key, key)
            elif item["shape"] and not self.nodes[key]["defined"]:
                # First only mentioned, and drawn here.
                self.nodes[key] |= {"shape": item["shape"], "time": item["time"], "defined": True}
            keys.append(key)
        for start, arrow, end in zip(keys, arrows, keys[1:]):
            if start and end and start != end:
                self.edges.append({"from": start, "to": end} | arrow)
            elif start and start == end:
                self.problems.append(f"The arrow from “{self.nodes[start]['text']}” to itself is left out. Put a step between, such as “wait”.")
