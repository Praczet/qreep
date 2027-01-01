"""The shopping list on a sheet of paper, and as a code for the phone.

The sheet is a PDF: two columns with a box to tick in front of everything. Nothing is sent to a printer before print_it().
"""

import re
import shutil
import subprocess

from recipe_source import RecipeError

WIDTH, HEIGHT, MARGIN, GAP = 595.0, 842.0, 46.0, 30.0
# A code with more in it is too fine for a phone.
MOST = 1400


def pdf(sheet, path):
    """`sheet` is {"title", "dishes", "groups": [[name, [{"said", "name"}]]], "home": [text]}. Returns how many pages it has."""
    try:
        import cairo
        import gi
        gi.require_version("Pango", "1.0")
        gi.require_version("PangoCairo", "1.0")
        from gi.repository import Pango, PangoCairo
    except (ImportError, ValueError) as problem:
        raise RecipeError(f"Python cannot draw the sheet ({problem}), so nothing was printed. Install python-cairo, python-gobject and pango, or copy the list with Ctrl+C.") from None

    surface = cairo.PDFSurface(str(path), WIDTH, HEIGHT)
    pen = cairo.Context(surface)
    column = (WIDTH - 2 * MARGIN - GAP) / 2

    def words(text, x, y, width, size, bold=False, grey=0.0, right=False, draw=True):
        layout = PangoCairo.create_layout(pen)
        # A point is a point here, not a dot of a screen.
        PangoCairo.context_set_resolution(layout.get_context(), 72)
        layout.set_font_description(Pango.FontDescription.from_string(f"Sans {'Bold ' if bold else ''}{size}"))
        layout.set_width(int(width * Pango.SCALE))
        layout.set_wrap(Pango.WrapMode.WORD_CHAR)
        layout.set_alignment(Pango.Alignment.RIGHT if right else Pango.Alignment.LEFT)
        layout.set_text(text, -1)
        if draw:
            pen.set_source_rgb(grey, grey, grey)
            pen.move_to(x, y)
            PangoCairo.show_layout(pen, layout)
        return layout.get_pixel_size()[1]

    top = MARGIN
    top += words(sheet["title"], MARGIN, top, WIDTH - 2 * MARGIN, 20, bold=True) + 2
    if sheet["dishes"]:
        top += words(sheet["dishes"], MARGIN, top, WIDTH - 2 * MARGIN, 10, grey=0.35)
    top += 16
    pages, side, y = 1, 0, top

    def room(height):
        """On to the next column, or the next sheet, when that much does not fit."""
        nonlocal pages, side, y, top
        if y + height <= HEIGHT - MARGIN:
            return
        side += 1
        if side == 2:
            pen.show_page()
            pages, side, top = pages + 1, 0, MARGIN
        y = top

    for name, items in sheet["groups"]:
        # A heading does not stand alone at the foot.
        room(50)
        y += words(name, MARGIN + side * (column + GAP), y, column, 12, bold=True) + 4
        for item in items:
            height = words(item["name"], 0, 0, column - 92, 11, draw=False)
            room(height + 5)
            x = MARGIN + side * (column + GAP)
            pen.set_source_rgb(0.25, 0.25, 0.25)
            pen.set_line_width(0.8)
            pen.rectangle(x + 0.5, y + 2.5, 10, 10)
            pen.stroke()
            words(item["said"], x + 16, y, 66, 11, right=True)
            words(item["name"], x + 92, y, column - 92, 11)
            y += height + 5
        y += 10
    if sheet["home"]:
        text = "Look if it is there: " + ", ".join(sheet["home"])
        room(words(text, 0, 0, column, 10, draw=False))
        words(text, MARGIN + side * (column + GAP), y, column, 10, grey=0.35)
    surface.finish()
    return pages


def printers():
    if not shutil.which("lpstat"):
        return []
    found = subprocess.run(["lpstat", "-e"], capture_output=True, text=True, timeout=10)
    return [name for name in found.stdout.split() if name]


def print_it(path, printer):
    if printer not in printers():
        raise RecipeError(f"There is no printer {printer} any more, so nothing was printed. Ctrl+P shows those that are there.")
    sent = subprocess.run(["lp", "-d", printer, "-t", "Shopping list", "-o", "media=A4", "--", str(path)], capture_output=True, text=True, timeout=30)
    if sent.returncode != 0:
        raise RecipeError(f"{printer} did not take the list: {sent.stderr.strip() or 'lp gave no reason'}. Nothing was printed.")


def code(text):
    """The text as the picture of a QR code, or "" when there is too much of it or no qrencode."""
    if not text.strip() or len(text.encode()) > MOST or not shutil.which("qrencode"):
        return ""
    if not text.isascii():
        # Without this mark some scanners take ½ and ż for Chinese.
        text = "\ufeff" + text
    made = subprocess.run(["qrencode", "-8", "-l", "L", "-m", "2", "-t", "SVG", "-o", "-"], input=text, capture_output=True, text=True, timeout=10)
    return re.sub(r"^.*?(?=<svg)", "", made.stdout, flags=re.S) if made.returncode == 0 else ""
