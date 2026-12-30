"""Quiet colours for code blocks, for bymymind and bymyheart. pandoc knows the languages.

A line comes out as small HTML: escaped, with <k> keyword, <q> string, <n> number and
<r> comment. The pages pick the colours. Tested by tools/bymymind/test_bymymind.py.
"""

import html
import itertools
import json
import textwrap
from html.parser import HTMLParser

# What people write after ``` and pandoc calls something else.
LANGUAGES = {"sql": "sqlmysql", "mysql": "sqlmysql", "mariadb": "sqlmysql", "sqlite": "sql", "shell": "bash", "console": "bash"}
# pandoc has thirty kinds of token. A quiet page needs four.
TOKENS = {"k": "kw cf dt im pp ex", "q": "st ch ss vs sc", "n": "dv bn fl cn", "r": "co do an cv in wa"}
TOKENS = {kind: tag for tag, kinds in TOKENS.items() for kind in kinds.split()}


class CodeReader(HTMLParser):
    """The code blocks of a page pandoc made: for each one [(text, tag)], see TOKENS."""

    def __init__(self):
        super().__init__()
        self.blocks = []
        self.tags = []
        self.inside = False

    def handle_starttag(self, tag, attrs):
        if tag == "code":
            self.inside = True
            self.blocks.append([])
        elif tag == "span":
            self.tags.append(TOKENS.get(dict(attrs).get("class", ""), ""))

    def handle_endtag(self, tag):
        if tag == "code":
            self.inside = False
        elif tag == "span":
            self.tags.pop()

    def handle_data(self, data):
        if self.inside:
            self.blocks[-1].append((data, next((tag for tag in reversed(self.tags) if tag), "")))


def colour(codes, version, pandoc):
    """[(language, text)] to one [(text, tag)] each. `pandoc(source, before, after)` runs it."""
    found = [[(text, "")] for _, text in codes]
    if not any(language for language, _ in codes):
        return found
    blocks = [{"t": "CodeBlock", "c": [["", [LANGUAGES.get(language, language)] if language else [], []], text]}
              for language, text in codes]
    page = CodeReader()
    page.feed(pandoc(json.dumps({"pandoc-api-version": version, "meta": {}, "blocks": blocks}), "json", "html"))
    page.close()
    # Colours are a bonus: a block that came back changed stays plain.
    if len(page.blocks) != len(found):
        return found
    return [new if "".join(part for part, _ in new) == old[0][0] else old for new, old in zip(page.blocks, found)]


def lines(parts, width):
    """[(plain, html)], wrapped at `width`; a tag never runs over the end of a line."""
    letters = [(letter, tag) for text, tag in parts for letter in text]
    found, at = [], 0
    for line in "".join(text for text, _ in parts).split("\n"):
        pieces = textwrap.wrap(line, width, subsequent_indent="    ", drop_whitespace=False,
                               break_on_hyphens=False) or [""]
        for number, piece in enumerate(pieces):
            indent = 4 if number else 0
            size = len(piece) - indent
            out = "&nbsp;" * indent
            for tag, run in itertools.groupby(letters[at:at + size], key=lambda letter: letter[1]):
                words = html.escape("".join(letter for letter, _ in run)).replace(" ", "&nbsp;")
                out += f"<{tag}>{words}</{tag}>" if tag else words
            found.append((piece, out))
            at += size
        at += 1
    return found
