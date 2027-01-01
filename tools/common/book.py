"""A Logseq page with `type:: book`, for bymymind and bymyheart: its cover, and what its
properties say as two short lines instead of a dozen raw ones.

The cover is the page's own, or the one Platen's shelf has fetched for it; nothing is fetched
here. Tested by tools/bymymind/test_bymymind.py.
"""

import datetime
import re
import sys
from pathlib import Path

sys.path.append(str(Path(__file__).resolve().parents[1] / "platen"))

NOW = ("in-progress", "reading")
MEDIA = {"audio": "audiobook", "audiobook": "audiobook", "kindle": "on Kindle", "ebook": "e-book", "e-book": "e-book",
         "epub": "e-book", "book": "on paper", "paper": "on paper", "paperback": "on paper", "hardcover": "on paper"}


def about(source, path):
    """{"title", "lines", "pictures"}, or None for every other page."""
    if not re.search(r"^type::\s*(\[\[)?book(\]\])?\s*$", source[:4000], flags=re.M | re.I):
        return None
    # Only now: most files are no books, and these bring the shelf along.
    from platen_books import page, shelf

    top = page.header(source)[0]
    facts = {name: page.bare(value) for name, value in top.items()}
    if facts.get("type", "").lower() != "book":
        return None
    title = facts.get("title") or path.stem
    cover = shelf.own_cover(path.parent.parent, path.stem, top)
    return {
        "title": title,
        "lines": [line for line in (whose(facts, title), how(facts, shelf.history(top))) if line],
        "pictures": [{"alt": title, "url": Path(cover).as_uri(), "path": cover}] if cover else [],
    }


def whose(facts, title):
    series = re.sub(r" - Series$", "", facts.get("series", ""))
    # "Magus Reborn 4" has said it already.
    if series and title.lower().startswith(series.lower()):
        series = ""
    writers = facts.get("author", "").split(", ")
    if len(writers) > 3:
        writers = [", ".join(writers[:2]) + f" and {len(writers) - 2} others"]
    volume = facts.get("volume") or facts.get("series-order", "")
    return " · ".join(part for part in (", ".join(writers), f"{series} {volume}".strip() if series else "", facts.get("published")) if part)


def how(facts, times):
    from platen_books.shelf import ordinal

    status = facts.get("status", "").lower()
    medium = (facts.get("medium") or facts.get("format", "")).strip()
    medium = MEDIA.get(medium.lower(), medium)
    if status in NOW and medium == "audiobook":
        said, medium = "listening now", ""
    elif status in NOW:
        said = "reading now"
    elif status == "finished":
        said = f"finished {day(facts.get('finished', ''))}".strip()
    else:
        said = status.replace("-", " ")
    # The one he is in the middle of has no date yet.
    count = len(times) + (status in NOW)
    often = f"{ordinal(count)} time" if count > 1 else ""
    return "  ".join(part for part in (", ".join(part for part in (said, often, medium) if part), stars(facts.get("rating", ""))) if part)


def day(value):
    try:
        date = datetime.date.fromisoformat(value)
    except ValueError:
        return ""
    return f"{date.day} {date:%B %Y}"


def stars(rating):
    found = re.match(r"\d+(\.\d+)?", rating)
    count = min(5, float(found[0])) if found else 0
    return "★" * int(count) + ("½" if count % 1 else "")
