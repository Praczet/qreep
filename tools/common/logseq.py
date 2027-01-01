"""What Logseq writes into its Markdown, for bymymind and bymyheart: its bookkeeping and its tasks.
Tested by the tests of both.
"""

import re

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
