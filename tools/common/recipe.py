"""A Logseq page with `type:: recipe`, for bymymind and bymyheart: its photo, and its properties as
two short lines. Tested by tools/bymyheart/test_bymyheart.py and tools/bymymind/test_bymymind.py.
"""

import re
import sys
from pathlib import Path

sys.path.append(str(Path(__file__).resolve().parents[1] / "platen"))

# What the last heading holds is for searching; the two lines say the best of it.
DATA = re.compile(r"^- ## About\n(?:  [\w-]+::.*(?:\n|\Z))+", flags=re.M)
ONLY_DATA = re.compile(DATA.pattern + r"(?=\n*(?:- |\Z))", flags=re.M)


def is_recipe(source):
    return re.search(r"^type::\s*(\[\[)?recipe(\]\])?\s*$", source[:4000], flags=re.M | re.I) is not None


def about(source, path):
    """{"title", "lines", "pictures"}, or None for every other page."""
    if not is_recipe(source):
        return None
    from platen_books import page, shelf

    top = page.header(source)[0]
    facts = {name: page.bare(value) for name, value in top.items()}
    if facts.get("type", "").lower() != "recipe":
        return None
    data = DATA.search(source)
    more = dict(re.findall(r"^  ([\w-]+):: *(.*)$", data[0], flags=re.M)) if data else {}
    title = facts.get("title") or path.stem
    cover = shelf.own_cover(path.parent.parent, path.stem, top)
    long, yours = facts.get("time", ""), facts.get("hands-on", "")
    lines = [
        [f"{long}, {yours} of it you" if long and yours and long != yours else long or yours, f"serves {facts['serves']}" if facts.get("serves") else "",
         f"makes {facts['makes']}" if facts.get("makes") else "", facts.get("mealtime", ""), more.get("effort", "")],
        [more.get("taste", ""), more.get("cuisine", ""), facts.get("author", "")]]
    return {
        "title": title,
        "lines": [said for line in lines if (said := " · ".join(part for part in line if part))],
        "pictures": [{"alt": title, "url": Path(cover).as_uri(), "path": cover}] if cover else [],
    }


def readable(source):
    """Without the heading that holds only data: the readers leave properties out, and it would stand there alone."""
    return ONLY_DATA.sub("", source) if is_recipe(source) else source
