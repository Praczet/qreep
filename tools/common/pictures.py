"""The pictures of a Markdown file, for bymymind and bymyheart. They leave the text and go
with it as a list; the pages draw a small round one beside the words.

A picture is {"alt", "url", "path"}, or {"alt", "url": "", "note"} when there is nothing to
show, and then the note says why. Nothing is ever fetched from the web: the server would know
what you read. Tested by tools/bymymind/test_bymymind.py.
"""

import re
from pathlib import Path
from urllib.parse import unquote

SHAPES = (".png", ".jpg", ".jpeg", ".gif", ".webp", ".svg", ".bmp", ".tif", ".tiff", ".ico")
SPACES = ("Space", "SoftBreak", "LineBreak")


def prepare(source):
    """Without the size Logseq writes behind a picture: ![x](y.png){:height 300, :width 400}."""
    return re.sub(r"(!\[[^\]\n]*\]\([^)\n]*\))\{:[^}\n]*\}", r"\1", source)


def take(inlines, folder):
    """(pictures, the other inlines). A picture of the web stays words inside a sentence, and
    so does a badge, which is a link around one."""
    alone = all(piece["t"] in ("Image", "Link", *SPACES) for piece in inlines)
    found, rest = [], []
    for piece in inlines:
        inner, linked = piece, False
        if piece["t"] == "Link" and len(piece["c"][1]) == 1:
            inner, linked = piece["c"][1][0], True
        picture = read(inner, Path(folder), alone and not linked) if inner["t"] == "Image" else None
        if picture:
            found.append(picture)
        else:
            rest.append(piece)
    while found and rest and rest[-1]["t"] in SPACES:
        rest.pop()
    while found and rest and rest[0]["t"] in SPACES:
        rest.pop(0)
    return found, rest


def name(picture):
    """What to call it where words are needed."""
    return picture["alt"] or Path(picture.get("path", "")).name or "a picture"


def read(image, folder, web):
    alt = words(image["c"][1]).strip()
    url = image["c"][2][0]
    if re.match(r"(https?:)?//", url):
        return {"alt": alt, "url": "", "note": f"This one is on the web, so it was not loaded: {url}"} if web else None
    local = re.sub(r"^file://", "", url)
    if re.match(r"[a-z][a-z0-9+.-]+:", local, flags=re.I):
        return None
    # A name may hold # or ?, so what is there wins over what a URL would mean.
    names = [local, local.split("#")[0], re.split(r"[?#]", local)[0]]
    places = [(folder / unquote(one)).resolve() for one in names if one]
    place = next((one for one in places if one.is_file()), places[-1] if places else None)
    # Logseq writes its sound and its PDFs the same way.
    if place is None or place.suffix.lower() not in SHAPES:
        return None
    if not place.is_file():
        return {"alt": alt, "url": "", "note": f"There is no picture at {place}"}
    return {"alt": alt, "url": place.as_uri(), "path": str(place)}


def words(inlines):
    out = ""
    for piece in inlines:
        kind, body = piece["t"], piece.get("c")
        if kind == "Str":
            out += body
        elif kind in SPACES:
            out += " "
        elif kind in ("Code", "Math"):
            out += body[1]
        elif kind in ("Link", "Image", "Span", "Quoted", "Cite"):
            out += words(body[1])
        elif isinstance(body, list):
            out += words(body)
    return out
