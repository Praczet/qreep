"""Every book page with what a shelf needs to show, and covers for pages that name none.

Fetched covers live in Platen's own data folder, by page name. The pages are only read.
"""
import datetime
import hashlib
import os
import re
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

from . import BookError, covers, page, search

# A cover nobody had is asked for again after this many days.
PATIENCE = 30


def store():
    return Path(os.environ.get("PLATEN_DATA_DIR") or "~/Data/qreep/platen").expanduser() / "covers"


def key(name):
    return hashlib.sha1(name.encode()).hexdigest()[:20]


def own_cover(folder, name, facts):
    """The picture the page names, or the one fetched for it."""
    named = re.search(r"\((\.\./assets/[^)]+)\)", facts.get("cover", ""))
    candidates = [Path(os.path.normpath(folder / "pages" / named[1]))] if named else []
    candidates += [store() / f"{key(name)}.{kind}" for kind in ("jpg", "png", "webp")]
    return next((str(path) for path in candidates if path.is_file()), "")


def sections(body):
    """Heading -> its entries, whatever the page is indented by. What stands above them is under ""."""
    found = {"": []}
    current = found[""]
    for line in body.splitlines():
        text = line.strip()
        heading = re.match(r"- #{1,6} (.+)$", text)
        if heading:
            current = found.setdefault(heading[1].strip(), [])
        elif text.strip("- "):
            current.append(re.sub(r"^- ", "", text))
    return found


def notes(parts):
    """Every line you can search, as you read it: no brackets, no stars, no block properties."""
    return [{"heading": name, "text": re.sub(r"\*\*(\S(?:.*?\S)?)\*\*", r"\1", page.bare(entry))}
            for name, entries in parts.items() for entry in entries if not re.match(r"[A-Za-z][\w-]*:: ?", entry)]


def day(value):
    try:
        return datetime.date.fromisoformat(page.bare(value)).isoformat()
    except ValueError:
        return ""


WHEN = re.compile(r"\d{4}(?:-\d\d(?:-\d\d)?)?")


def entries(facts):
    """history:: as its entries, "[[2026-03-02]] audio", oldest first. A page from before has only finished::, which is then the first."""
    found = [text.strip() for text in facts.get("history", "").split(",") if text.strip()]
    last = day(facts.get("finished", ""))
    if last and not any(last in text for text in found):
        found.append(entry(last, facts.get("medium") or facts.get("format", "")))
    return sorted(found, key=when)


def entry(date, medium):
    return f"[[{date}]] {page.bare(medium)}".strip()


def when(text):
    """Its date. Somebody who only remembers the year writes only the year."""
    found = WHEN.search(text)
    return found[0] if found and (len(found[0]) < 10 or day(found[0])) else ""


def history(facts):
    """Every time it was finished, oldest first."""
    return [{"date": when(text), "medium": page.bare(text).replace(when(text), "", 1).strip().lower()} for text in entries(facts) if when(text)]


def last_day(found):
    return max((when(text) for text in found if len(when(text)) == 10), default="")


def ordinal(number):
    return f"{number}{'th' if 10 < number % 100 < 14 else {1: 'st', 2: 'nd', 3: 'rd'}.get(number % 10, 'th')}"


def books(folder, with_notes=True):
    """Without notes nothing you wrote on a page is in the answer, only its properties."""
    found = []
    for path in sorted((folder / "pages").glob("*.md")):
        try:
            text = path.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            continue
        facts, at = page.header(text)
        if facts.get("type", "").lower() != "book":
            continue
        parts = sections(text[at:])
        takeaway = next((entries[0] for name, entries in parts.items() if "takeaway" in name.lower() and entries), "")
        about = next((entries for name, entries in parts.items() if page.FILLED.get(page.plain(name)) == "premise" and entries), [])
        personal = any(entries for name, entries in parts.items() if re.search(r"personal|memorable|thoughts|observation|narration|quotes|phrases|highlights", name, re.I))
        rating = re.match(r"\d+(\.\d+)?", facts.get("rating", ""))
        found.append({
            "page": path.stem, "path": str(path), "title": facts.get("title") or path.stem, "author": page.bare(facts.get("author", "")),
            "series": page.bare(facts.get("series", "")), "volume": facts.get("volume") or facts.get("series-order", ""),
            "year": facts.get("published", ""), "status": facts.get("status", "").lower() or "no status",
            "medium": (facts.get("medium") or facts.get("format", "")).lower(), "rating": float(rating[0]) if rating else 0,
            "finished": last_day(entries(facts)), "history": history(facts), "tags": page.bare(facts.get("tags", "")), "takeaway": takeaway, "about": " ".join(about)[:600],
            # Your own words are what makes it a note; facts and a takeaway alone are a stub.
            "stub": not personal, "notes": notes(parts), "cover": own_cover(folder, path.stem, facts),
        })
        if not with_notes:
            for name in ("takeaway", "about", "notes"):
                del found[-1][name]
    return found


def is_it(book, title, match):
    # Some editions are catalogued as "Soulsmith (Cradle) (Volume 2)".
    if search.words(re.sub(r"\([^)]*\)", "", match["title"])) != search.words(title):
        return False
    ours = " ".join(search.words(book["author"].split(",")[0]))
    # Close enough for a typo in the name, not for another writer.
    return any(search.likeness(ours, " ".join(search.words(name))) > 0.75 for name in match["authors"])


def set_facts(text, facts):
    """The page with these properties changed or added at the end of its head; nothing else moves."""
    ending = "\r\n" if "\r\n" in text else "\n"
    _found, at = page.header(text)
    lines = text[:at].splitlines(keepends=True)
    for name, value in facts.items():
        line = f"{name}:: {value}".rstrip() + ending
        place = next((index for index, old in enumerate(lines) if old.lower().startswith(name + "::")), None)
        if place is None:
            lines.append(line)
        else:
            lines[place] = line
    return "".join(lines) + text[at:]


def matches(book):
    """(the title it was looked up by, the sources' candidates that are this book)"""
    title = book["title"]
    # "Dungeon Crawler Carl 1" is a name only this graph uses.
    if book["series"] and re.fullmatch(re.escape(book["series"]) + r" 1", title):
        title = book["series"]
    found = search.look("", title, book["author"].split(",")[0])
    if not any(match["cover"] and is_it(book, title, match) for match in found):
        found += search.look("", title)
    return title, [match for match in found if is_it(book, title, match)]


def fetch_one(book):
    """The path of its new cover, or an empty text."""
    folder = store()
    folder.mkdir(parents=True, exist_ok=True)
    missing = folder / f"{key(book['page'])}.none"
    for match in matches(book)[1]:
        if match["cover"]:
            picture = covers.download(match["cover"])
            if picture:
                path = folder / f"{key(book['page'])}.{picture[1]}"
                part = path.with_suffix(".part")
                part.write_bytes(picture[0])
                os.replace(part, path)
                missing.unlink(missing_ok=True)
                return str(path)
    missing.touch()
    return ""


def fetch_missing(folder):
    """Yields (page, cover) as they arrive. A source that is down is asked again next time."""
    wanted = []
    for book in books(folder):
        missing = store() / f"{key(book['page'])}.none"
        if not book["cover"] and not (missing.exists() and time.time() - missing.stat().st_mtime < PATIENCE * 86400):
            wanted.append(book)
    with ThreadPoolExecutor(3) as pool:
        jobs = {pool.submit(fetch_one, book): book for book in wanted}
        for job in as_completed(jobs):
            try:
                yield jobs[job]["page"], job.result()
            except (BookError, OSError):
                continue
