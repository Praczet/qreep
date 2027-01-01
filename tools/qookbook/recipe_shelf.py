"""The recipe pages as the Qookbook page shows them: read here once, so QML only draws.

read() is {"page", "path", "draft", "title", "alias", "meals", "minutes", "time", "serves", "makes", "lines", "cover",
"ingredients", "steps", "tips", "mine", "diagram", "words", "look": what to check in a draft}. An amount is a number with its unit, so the page can count for more people.
"""

import importlib.machinery
import importlib.util
import re
from pathlib import Path

import recipe
import soul_diagram
from platen_books import page, shelf
from recipe_ai import tokens

FRACTIONS = {"½": 1 / 2, "⅓": 1 / 3, "⅔": 2 / 3, "¼": 1 / 4, "¾": 3 / 4, "⅛": 1 / 8}
NUMBER = rf"\d+(?:[.,]\d+)?(?: ?[{''.join(FRACTIONS)}]|(?: \d+)?/\d+)?|[{''.join(FRACTIONS)}]"
UNITS = ("kg|g|mg|ml|cl|dl|l|tsp|tbsp|cups?|cloves?|sprigs?|slices?|cans?|tins?|packs?|bunch(?:es)?|handfuls?|pinch(?:es)?|sticks?|stalks?|leaf|leaves|"
         "pieces?|balls?|heads?|big|small|medium|large")
AMOUNT = re.compile(rf"(?:about )?({NUMBER})(?: ?(?:-|–|to) ?({NUMBER}))?(?: ?((?:(?:level|heaped|heaping) )?(?:{UNITS}))\b)?(?: (?!of\b)|$| of )", re.I)
WORDS = re.compile(r"(\?|a pinch|a little|a handful|a few)(?: of)?(?: |$)", re.I)
STEPS = ("steps", "method", "directions", "preparation")


def bymysoul():
    tool = Path(__file__).resolve().parents[1] / "bymysoul/bymysoul"
    loader = importlib.machinery.SourceFileLoader("bymysoul_tool", str(tool))
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader("bymysoul_tool", loader))
    loader.exec_module(module)
    return module


BLOCKS = bymysoul().blocks


def recipes(graph):
    """Every page with type:: recipe, by title."""
    found = []
    for path in sorted((graph / "pages").glob("*.md")):
        try:
            source = path.read_text(encoding="utf-8").replace("\r\n", "\n")
        except (OSError, UnicodeDecodeError):
            continue
        if recipe.is_recipe(source) and (one := read(source, path)):
            found.append(one)
    return found


def drafts(notes, graph):
    """What the importer made and nobody has saved yet."""
    found = []
    for note in notes:
        if not note.get("new") or not (one := read(note["new"]["top"] + "\n" + note["text"], graph / "pages" / f"{note['page']}.md")):
            continue
        picture = note["new"].get("picture")
        found.append(one | {"draft": True, "path": "", "look": note["new"].get("look", []), "cover": picture["from"] if picture and Path(picture["from"]).is_file() else ""})
    return found


def read(source, path):
    known = recipe.about(source, path)
    if not known:
        return None
    top, at = page.header(source)
    facts = {name: page.bare(value) for name, value in top.items()}
    parts = {name.lower(): entries for name, entries in shelf.sections(source[at:]).items()}
    data = dict(re.findall(r"^\s*([\w-]+):: *(.*)$", "\n".join(parts.get("about", [])), flags=re.M))
    steps = [step(text) for name in STEPS for text in parts.get(name, [])]
    ingredients = [ingredient(plain(text)) for text in parts.get("ingredients", [])]
    words = [known["title"], facts.get("alias", ""), facts.get("mealtime", ""), facts.get("author", ""), *(one["name"] for one in ingredients),
             *(page.bare(value).replace("#", " ") for name, value in data.items() if name not in ("kcal", "keeps"))]
    return {
        "page": path.stem, "path": str(path), "draft": False, "look": [], "title": known["title"], "alias": facts.get("alias", ""),
        "meals": listed(facts.get("mealtime", "").lower()), "minutes": minutes(facts.get("time", "")), "time": facts.get("time", ""),
        "serves": facts.get("serves", ""), "makes": facts.get("makes", ""), "lines": known["lines"],
        "cover": known["pictures"][0]["path"] if known["pictures"] else "", "ingredients": ingredients, "steps": steps,
        "tips": [plain(text) for text in parts.get("good to know", [])], "mine": [plain(text) for text in parts.get("my notes", [])],
        "diagram": diagram(source, steps), "words": " ".join(word for word in words if word)}


def plain(text):
    return re.sub(r"\*\*(\S(?:.*?\S)?)\*\*", r"\1", page.bare(text))


def listed(text):
    return [word.strip() for word in text.split(",") if word.strip()]


def minutes(text):
    """ "1 h 20 min" is 80. Nothing it can read is 0."""
    return round(sum(float(number.replace(",", ".")) * (60 if unit == "h" else 1) for number, unit in re.findall(r"(\d+(?:[.,]\d+)?) ?(h|min)", text)))


def step(text):
    """The words in front, which are bold, and the rest."""
    found = re.match(r"\*\*(\S(?:.*?\S)?)\*\*\s*(.*)$", text)
    return {"title": plain(found[1]), "text": plain(found[2])} if found else {"title": "", "text": plain(text)}


def number(text):
    """ "1½", "1 1/2" and "0,5" as a number."""
    text, extra = text.replace(",", "."), 0
    if text[-1] in FRACTIONS:
        text, extra = text[:-1].strip(), FRACTIONS[text[-1]]
    elif "/" in text:
        whole, _, rest = text.rpartition(" ")
        over, under = rest.split("/")
        text, extra = whole, int(over) / int(under) if int(under) else 0
    return float(text or 0) + extra


def ingredient(text):
    """ "1 big onion, about 200 g" is {"count": 1, "to": None, "unit": "big", "said": "1 big", "name": "onion", "note": "about 200 g"}."""
    found = AMOUNT.match(text)
    words = None if found else WORDS.match(text)
    rest = text[(found or words).end():] if found or words else text
    name, _, note = re.sub(r"(, |: | \()", "\0", rest, count=1).partition("\0")
    if re.search(r" \(", rest) and note.endswith(")") and "(" not in note:
        note = note[:-1]
    said = (found or words)[0].strip().removesuffix(" of") if found or words else ""
    return {"count": number(found[1]) if found else None, "to": number(found[2]) if found and found[2] else None,
            "unit": found[3] or "" if found else "", "said": said, "name": name.strip() or text, "note": note.strip()}


def diagram(source, steps):
    """The first one on the page, and for each of its boxes the step that tells more, or -1."""
    found = next(iter(BLOCKS(source)), None)
    if not found:
        return None
    drawn = soul_diagram.diagram(found[2], found[0], found[1])
    return drawn | {"steps": [belongs(node, steps) for node in drawn["nodes"]]}


def stems(text):
    return [word[:4] for word in tokens(text) if len(word) > 2]


def belongs(node, steps):
    """A box says in a few words what one step says in full. Words that few steps have count most, and the first
    word of the box most of all: it is what you do."""
    wanted = stems(node["text"])
    written = [set(stems(one["title"] + " " + one["text"])) for one in steps]
    scores = []
    for at, have in enumerate(written):
        score = sum(1 / sum(word in other for other in written) for word in dict.fromkeys(wanted) if word in have)
        score += 0.5 if wanted and wanted[0] in have else 0
        score += 0.8 if node["time"] and node["time"] in steps[at]["text"] else 0
        # Of two that fit as well, the one that comes at about that time.
        scores.append(score - 0.4 * abs(node["along"] - at / max(1, len(steps) - 1)))
    best = max(range(len(scores)), key=scores.__getitem__, default=-1)
    return best if best >= 0 and scores[best] > 0.3 else -1
