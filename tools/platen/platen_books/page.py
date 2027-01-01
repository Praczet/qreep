"""The book's page in Logseq: the template from the graph, duplicates, and the file."""
import os
import re
from pathlib import Path

from .search import fit, likeness, words

FALLBACK = ["One-line takeaway", "Main characters", "What it’s about", "Memorable things", "Personal note"]
# Headings the AI may fill. Everything else in the template is the reader's.
FILLED = {"main characters": "characters", "characters": "characters", "whats it about": "premise", "what its about": "premise",
          "premise": "premise", "world and magic system": "world", "worldbuilding": "world", "themes": "themes"}
EXTRA = [("World and magic system", "world"), ("Themes", "themes")]


def plain(text):
    return re.sub(r"[^a-z0-9 ]", "", text.lower().replace("’", "").replace("'", "")).strip()


def one_line(text):
    return " ".join(str(text).split())


def file_name(title):
    """Logseq's triple-lowbar names."""
    name = re.sub(r'[<>:"|?*#\\%\x00-\x1f]', lambda match: f"%{ord(match[0]):02X}", title)
    return name.replace("/", "___") + ".md"


def header(text):
    """The page properties at the top, and where the rest starts."""
    found, at = {}, 0
    for line in text.splitlines(keepends=True):
        match = re.match(r"([A-Za-z][\w-]*):: ?(.*)$", line.rstrip("\r\n"))
        if not match:
            break
        found[match[1].lower()] = match[2].strip()
        at += len(line)
    return found, at


def bare(value):
    return re.sub(r"\[\[([^\]]*)\]\]", r"\1", value).strip()


def library(graph):
    """Every page with type:: book."""
    books = []
    for path in sorted((graph / "pages").glob("*.md")):
        try:
            facts, _at = header(path.read_text(encoding="utf-8"))
        except (OSError, UnicodeDecodeError):
            continue
        if facts.get("type") == "book":
            books.append({"page": path.stem, "title": facts.get("title") or path.stem, "author": bare(facts.get("author", "")),
                          "status": facts.get("status", ""), "series": bare(facts.get("series", "")), "tags": re.findall(r"#([^\s#,\[\]]+)", facts.get("tags", ""))})
    return books


def owned(query, books, limit=3):
    scored = [(fit(query, book["title"], [book["author"]]), book) for book in books]
    return [book for score, book in sorted(scored, key=lambda pair: -pair[0])[:limit] if score >= 0.8]


def same_book(title, authors, books):
    for book in books:
        if words(book["title"]) == words(title):
            theirs, ours = words(book["author"]), words(" ".join(authors))
            if not theirs or not ours or any(likeness(one, other) > 0.8 for one in theirs for other in ours if len(one) > 2):
                return book
    return None


def known_series(book, books):
    """The name this series already has here: "Red Rising" is filed as "Red Rising Saga"."""
    if not book["series"]:
        return ""
    ours = set(words(book["series"]))
    for other in books:
        theirs = set(words(other["series"]))
        if theirs and (ours <= theirs or theirs <= ours) and set(words(other["author"])) & set(words(" ".join(book["authors"]))):
            return other["series"]
    return book["series"]


def headings(graph):
    """The sections of the graph's own book template."""
    try:
        lines = (graph / "pages" / "Templates.md").read_text(encoding="utf-8").splitlines()
    except (OSError, UnicodeDecodeError):
        return FALLBACK
    found, inside = [], False
    for line in lines:
        if line.startswith("- "):
            inside = line.strip() == "- template:: book"
        elif inside and (match := re.match(r"\t- ## (.+)$", line)):
            found.append(match[1].strip())
    return found or FALLBACK


def tag_names(book, content, books):
    known = {}
    for entry in books:
        for tag in entry["tags"]:
            known.setdefault(tag.lower(), tag)
    names = ["Books"]
    for genre in (book.get("genres") or []) + (content["genres"] if content else []):
        name = "".join(word[:1].upper() + word[1:] for word in re.findall(r"[^\W_]+", re.sub(r"\b(novel|fiction) ?$", "", genre) or genre))
        name = known.get(name.lower(), name)
        if name and name.lower() not in [other.lower() for other in names]:
            names.append(name)
    return names[:6]


def entries(content):
    """What the AI wrote, as {kind of section: lines}."""
    if not content:
        return {"premise": [], "characters": [], "world": [], "themes": []}
    written = {
        "premise": content["premise"], "themes": content["themes"],
        "characters": [f"{entry['name']} — {entry['role']}" for entry in content["characters"]],
        "world": [f"**{one_line(entry['name'])}** — {entry['text']}" for entry in content["world"] + content["magic"]],
    }
    # A "::" in a sentence would turn it into a property.
    return {kind: [line for line in (one_line(entry).replace("::", ":") for entry in lines) if line] for kind, lines in written.items()}


def arranged(sections, written):
    """The template's headings, with those of EXTRA that have something to say."""
    names = list(sections)
    present = {FILLED.get(plain(name)) for name in names}
    after = next((index for index, name in enumerate(names) if FILLED.get(plain(name)) == "premise"), 0) + 1
    for name, kind in reversed(EXTRA):
        if kind not in present and written.get(kind):
            names.insert(after, name)
    return names


def build(book, content, sections, tags, status, medium, cover):
    facts = [("type", "book"), ("title", one_line(book["title"])), ("author", ", ".join(f"[[{one_line(name)}]]" for name in book["authors"]))]
    if book["series"]:
        facts.append(("series", f"[[{one_line(book['series'])}]]"))
    facts += [(key, one_line(book[source])) for key, source in (("volume", "volume"), ("published", "year"), ("isbn", "isbn")) if book.get(source)]
    facts += [("tags", " ".join("#" + tag for tag in tags)), ("status", status), ("medium", medium), ("rating", ""), ("finished", "0000-00-00"), ("history", "")]
    if cover:
        facts += [("cover", f"![cover](../assets/{cover})"), ("cover-source", book["coverSource"])]

    written = entries(content)
    lines = [f"{key}:: {value}".rstrip() for key, value in facts] + [""]
    for name in arranged(sections, written):
        lines.append(f"- ## {name}")
        lines += [f"\t- {entry}" for entry in written.get(FILLED.get(plain(name)), [])] or ["\t-"]
    return "\n".join(lines) + "\n"


def create(path, data):
    """Never over something that is there."""
    path.parent.mkdir(parents=True, exist_ok=True)
    handle = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o644)
    with os.fdopen(handle, "wb") as file:
        file.write(data)
