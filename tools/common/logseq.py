"""What Logseq writes into its Markdown, for bymymind and bymyheart: its bookkeeping, its tasks,
and the day of a journal page. Tested by the tests of both.
"""

import datetime
import re
from pathlib import Path

# As pandoc gives them: "- [ ]" is a box already.
BOXES = {"☐": "todo", "☒": "done"}
STATES = {"TODO": "todo", "LATER": "todo", "WAITING": "todo", "WAIT": "todo", "DOING": "doing", "NOW": "doing", "IN-PROGRESS": "doing",
          "DONE": "done", "CANCELED": "canceled", "CANCELLED": "canceled"}


def state(word, more):
    """What the first word of a list item says about it, or "". A lone TODO is a word."""
    return BOXES.get(word) or (STATES.get(word, "") if more else "")


def prepare(source):
    """(text, title) without front matter and bookkeeping; code blocks are left alone."""
    source = re.sub(r"\A---\n.*?\n---\n", "", source, flags=re.S)
    kept, title, fence, logbook = [], "", "", False
    for line in source.split("\n"):
        bare = re.sub(r"^\s*(?:[-*+] )?\s*", "", line)
        ticks = re.match(r"`{3,}|~{3,}", bare)
        if fence:
            if ticks and ticks[0].startswith(fence) and not bare.strip("`~ "):
                fence = ""
            kept.append(line)
            continue
        if ticks:
            fence = ticks[0]
        elif logbook or bare == ":LOGBOOK:":
            logbook = bare != ":END:"
            continue
        elif found := re.match(r"([\w-]+)::(?: (.*))?$", bare):
            value = (found[2] or "").strip()
            if found[1] == "title":
                title = value
            if found[1] == "collapsed" and value == "true" and kept:
                kept[-1] += " <!-- map: fold -->"
            continue
        elif re.match(r"(SCHEDULED|DEADLINE): <", bare):
            continue
        kept.append(line)
    return "\n".join(kept), title


def day(path, folder, today=None):
    """{"day", "weekday", "title", "line"} of a page in the journal folder, or None."""
    found = re.fullmatch(r"(\d{4})[_-](\d\d)[_-](\d\d)", path.stem)
    if not found or not folder or path.parent.resolve() != Path(folder).expanduser().resolve():
        return None
    try:
        date = datetime.date(*map(int, found.groups()))
    except ValueError:
        return None
    line = [f"{date:%B %Y}", f"week {date.isocalendar().week}", ago(date, today or datetime.date.today())]
    return {"day": str(date.day), "weekday": f"{date:%A}", "title": f"{date:%A}, {date.day} {date:%B %Y}",
            "line": " · ".join(part for part in line if part)}


def ago(date, today):
    days = (today - date).days
    if days in (-1, 0, 1):
        return {-1: "tomorrow", 0: "today", 1: "yesterday"}[days]
    if 1 < days < 7:
        return f"{days} days ago"
    years = today.year - date.year
    if years > 0 and (date.month, date.day) == (today.month, today.day):
        return "a year ago today" if years == 1 else f"{years} years ago today"
    return ""
