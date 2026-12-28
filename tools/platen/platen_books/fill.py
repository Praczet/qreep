"""What a book page you have already is missing: which properties, which sections, and with what.

Only what is empty is ever filled. The AI gets the title, author, series and year, never your text.
"""
import re

from . import BookError, metadata, page, search, shelf

FACTS = ("series", "volume", "published", "isbn", "tags")


def missing_facts(facts):
    # Older pages keep the volume as series-order.
    have = {**facts, "volume": facts.get("volume") or facts.get("series-order", "")}
    return [key for key in FACTS if not have.get(key, "").strip()]


def sections(text):
    """[(heading, has something in it)], from the paper's form of a page or the page's own."""
    found = []
    for line in text.split("\n"):
        line = line.strip()
        heading = re.match(r"(?:- )?#{1,6} (.+)$", line)
        if heading:
            found.append([heading[1].strip(), False])
        elif found and line.strip("- ") and not re.match(r"(?:- )?[A-Za-z][\w-]*::( |$)", line):
            found[-1][1] = True
    return found


def empty_kinds(text):
    full = {page.FILLED.get(page.plain(name)) for name, is_full in sections(text) if is_full}
    return [kind for kind in ("premise", "characters", "world", "themes") if kind not in full]


def look_up(facts):
    """The book in the sources, or None. Only the same title by the same author will do."""
    if not search.words(page.bare(facts.get("author", ""))):
        raise BookError("This page names no author, so the wrong book could be found. Fill in author:: at the top of the page in Logseq, "
                        "then try again. Nothing was changed.")
    book = {"title": facts["title"], "author": page.bare(facts["author"]), "series": page.bare(facts.get("series", ""))}
    title, found = shelf.matches(book)
    best = search.rank(f"{title} {book['author']}", found, 1)
    return metadata.resolve(best)[0] if best else None


def described(facts, found):
    """The book for the AI: what your page says first, then what was found."""
    found = found or {}
    return {"title": facts["title"], "authors": [name.strip() for name in page.bare(facts["author"]).split(",") if name.strip()],
            "year": facts.get("published") or found.get("year") or "", "series": page.bare(facts.get("series", "")) or found.get("series", ""),
            "volume": facts.get("volume") or facts.get("series-order") or found.get("volume", "")}


def new_facts(facts, found, content, books):
    """{property: value} for the empty ones that somebody knows."""
    known = {}
    if found:
        series = page.known_series(found, books)
        ours, theirs = (set(search.words(name)) if name else set() for name in (page.bare(facts.get("series", "")), series))
        # A volume counts within its series, so it is no use in another one.
        same = not ours or bool(theirs) and (ours <= theirs or theirs <= ours)
        known = {"series": f"[[{page.one_line(series)}]]" if series else "", "volume": found["volume"] if series and same else "",
                 "published": found["year"], "isbn": found["isbn"]}
    tags = page.tag_names(found or {}, content, books)
    # "Books" alone says nothing about it.
    known["tags"] = " ".join("#" + tag for tag in tags) if len(tags) > 1 else ""
    return {key: page.one_line(known[key]) for key in missing_facts(facts) if known.get(key)}


def new_sections(text, content, headings):
    """({heading: entries}, the order of all headings), for the empty sections only."""
    written = {kind: entries for kind, entries in page.entries(content).items() if kind in empty_kinds(text)}
    names = page.arranged(headings, written)
    # Your own name for a section goes before the template's.
    own = {page.FILLED.get(page.plain(name)): name for name, _full in reversed(sections(text))}
    note = {}
    for name in names:
        kind = page.FILLED.get(page.plain(name))
        if written.get(kind):
            note[own.get(kind, name)] = written.pop(kind)
    return note, names
