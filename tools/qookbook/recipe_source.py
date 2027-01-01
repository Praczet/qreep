"""Gets a recipe from a link, a file, or the recipe itself as text: its text, and the facts the page states as data.

Most recipe sites describe their recipe for search engines, as JSON-LD or as microdata. Those facts
are copied, so nobody can get them wrong.
"""

import json
import re
import shutil
import subprocess
import urllib.error
import urllib.parse
import urllib.request
from html.parser import HTMLParser
from pathlib import Path

AGENT = "Mozilla/5.0 (compatible; qookbook/1.0)"
LIMIT = 8_000_000
# What the AI gets to read. Recipe pages like to tell a long story first.
LETTERS = 16_000
# Fewer words are no recipe.
ENOUGH = 20
VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"}
SKIPPED = {"script", "style", "noscript", "svg", "template", "nav", "footer", "form", "button", "select", "iframe"}
BLOCKS = {"p", "li", "div", "br", "tr", "ul", "ol", "section", "article", "h1", "h2", "h3", "h4", "h5", "h6", "dt", "dd", "figcaption"}


class RecipeError(Exception):
    pass


def kind_of(source):
    """(link | file | text, the source itself), for whatever somebody pastes."""
    source = source.strip().strip("'\"")
    links = re.findall(r"https?://[^\s<>\"]+", source, re.I)
    words = len(source.split())
    # A phone shares "Look at this! https://…".
    if len(links) == 1 and words < ENOUGH:
        return "link", links[0].rstrip(".,;)") if words > 1 else source
    if "\n" in source or words >= ENOUGH:
        return "text", source
    return "file", source


def read(source):
    """{"source", "host", "text", "facts"}. Text has no source."""
    kind, source = kind_of(source)
    if kind == "text":
        text = squeeze(source)
        if len(text.split()) < ENOUGH:
            raise RecipeError(f"This text has only {len(text.split())} words, which is too short for a recipe. Copy the ingredients and the steps too.")
        return {"source": "", "host": "The pasted text", "text": shorten(text, {}), "facts": {}}
    if kind == "link":
        source = tidy(source)
        data, kind, charset = fetch(source)
        host = urllib.parse.urlsplit(source).hostname.removeprefix("www.")
    elif re.match(r"[a-z][a-z0-9+.-]*://", source, re.I) and not source.startswith("file://"):
        raise RecipeError(f"{source} is not a web link. It has to start with https:// or http://.")
    else:
        path = Path(urllib.parse.unquote(source.removeprefix("file://"))).expanduser()
        if not path.is_file():
            raise RecipeError(f"There is no file {path}. Give a link that starts with https://, the path of a PDF, or the whole text of a recipe.")
        if path.stat().st_size > 50_000_000:
            raise RecipeError(f"{path} is larger than 50 MB; that is a whole book, not a recipe.")
        data, kind, charset, source, host = path.read_bytes(), path.suffix.lower(), "utf-8", str(path), path.name
    if data.startswith(b"%PDF"):
        text, facts = pdf_text(data, host), {}
    elif kind in (".txt", ".md") or "text/plain" in kind:
        text, facts = data.decode(charset, "replace"), {}
    else:
        text, facts = page(data.decode(charset, "replace"), source)
    if len(text.split()) < ENOUGH and not facts.get("ingredients"):
        raise RecipeError(f"There is almost no text in {host}. " + ("It is probably a scan, and reading pictures is not possible yet."
                          if data.startswith(b"%PDF") else "The page may need a login or a browser. Save it there as a PDF and give me that file."))
    return {"source": source, "host": host, "text": shorten(text, facts), "facts": facts}


def tidy(url):
    """Without what only tells the site where you came from."""
    parts = urllib.parse.urlsplit(url)
    query = [(key, value) for key, value in urllib.parse.parse_qsl(parts.query, keep_blank_values=True)
             if not re.match(r"utm_|fbclid$|gclid$|mc_[ce]id$|igshid$", key)]
    return urllib.parse.urlunsplit(parts._replace(query=urllib.parse.urlencode(query), fragment=""))


def fetch(url):
    address = urllib.parse.quote(url, safe=":/?#[]@!$&'()*+,;=%~")
    request = urllib.request.Request(address, headers={"User-Agent": AGENT, "Accept": "text/html,application/pdf;q=0.9,*/*;q=0.5"})
    try:
        with urllib.request.urlopen(request, timeout=25) as reply:
            data = reply.read(LIMIT + 1)
            kind, charset = reply.headers.get("Content-Type", ""), reply.headers.get_content_charset()
    except (urllib.error.URLError, TimeoutError, OSError, ValueError) as problem:
        code = getattr(problem, "code", None)
        hint = " The site does not let programs in. Save the page in your browser as a PDF and give me that file." if code in (401, 403, 429, 503) else ""
        raise RecipeError(f"{urllib.parse.urlsplit(url).hostname} did not give me the page ({code or getattr(problem, 'reason', problem)}).{hint}") from None
    if len(data) > LIMIT:
        raise RecipeError(f"{url} is larger than {LIMIT // 1_000_000} MB, so it is not a recipe page.")
    if not charset:
        named = re.search(rb"charset=[\"']?([\w-]+)", data[:3000])
        charset = named[1].decode() if named else "utf-8"
    try:
        "".encode(charset)
    except LookupError:
        charset = "utf-8"
    return data, kind, charset


def pdf_text(data, name):
    if not shutil.which("pdftotext"):
        raise RecipeError("pdftotext is not installed, and it reads the PDF. Install it: sudo pacman -S poppler")
    try:
        done = subprocess.run(["pdftotext", "-enc", "UTF-8", "-l", "12", "-", "-"], input=data, capture_output=True, timeout=30)
    except subprocess.TimeoutExpired:
        raise RecipeError(f"pdftotext did not finish {name} within 30 seconds.") from None
    if done.returncode != 0:
        raise RecipeError(f"{name} cannot be read as a PDF: {done.stderr.decode(errors='replace').strip()[:200]}")
    return squeeze(done.stdout.decode("utf-8", "replace"))


def squeeze(text):
    lines = [" ".join(line.split()) for line in text.replace("\f", "\n").split("\n")]
    return "\n".join(line for line in lines if line)


def shorten(text, facts):
    """The part with the recipe, when there is a lot around it."""
    if len(text) <= LETTERS:
        return text
    at = next((place for line in facts.get("ingredients", []) if (place := text.find(line)) >= 0), 0)
    start = max(0, at - 2500)
    return text[start:start + LETTERS]


# --- a web page ---------------------------------------------------------------

class Page(HTMLParser):
    """Its text, its JSON-LD, its picture, and the microdata of its recipe."""

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.stack, self.text, self.data, self.recipes, self.picture = [], [], [], [], ""

    def handle_starttag(self, tag, attributes):
        facts = {key: value or "" for key, value in attributes}
        if tag == "meta" and facts.get("property", facts.get("name")) == "og:image" and not self.picture:
            self.picture = facts.get("content", "")
        if tag in BLOCKS:
            self.text.append("\n")
        scope = {} if "itemscope" in facts else None
        if scope is not None and re.search(r"schema\.org/Recipe\b", facts.get("itemtype", "")):
            self.recipes.append(scope)
        value = next((facts[key] for key in ("content", "datetime", "src", "href") if facts.get(key)), None) if tag not in ("span", "div", "li", "p") or "content" in facts else None
        names = facts.get("itemprop", "").split()
        owner = next((entry["scope"] for entry in reversed(self.stack) if entry["scope"] is not None), None)
        entry = {"tag": tag, "scope": scope, "names": names if owner is not None else [], "owner": owner, "value": value, "said": [],
                 "skip": tag in SKIPPED, "json": tag == "script" and "ld+json" in facts.get("type", "")}
        if tag in VOID:
            self.finish(entry)
        else:
            self.stack.append(entry)

    def handle_endtag(self, tag):
        if tag in BLOCKS:
            self.text.append("\n")
        if any(entry["tag"] == tag for entry in self.stack):
            while self.finish(self.stack.pop()) != tag:
                pass

    def finish(self, entry):
        said = " ".join("".join(entry["said"]).split())
        if entry["json"]:
            self.data.append("".join(entry["said"]))
        for name in entry["names"]:
            entry["owner"].setdefault(name, []).append({"text": said, **entry["scope"]} if entry["scope"] is not None else entry["value"] or said)
        return entry["tag"]

    def handle_data(self, data):
        for entry in self.stack:
            if entry["names"] or entry["json"]:
                entry["said"].append(data)
        if not any(entry["skip"] for entry in self.stack):
            self.text.append(data)


def page(source, url):
    """(text, facts)"""
    reader = Page()
    reader.feed(source)
    reader.close()
    while reader.stack:
        reader.finish(reader.stack.pop())
    facts = {}
    for block in reader.data:
        try:
            found = find_recipe(json.loads(block, strict=False))
        except ValueError:
            continue
        if found:
            facts = told(found)
            break
    for recipe in reader.recipes:
        for key, value in told(recipe).items():
            facts.setdefault(key, value)
    facts.setdefault("image", reader.picture)
    facts["image"] = urllib.parse.urljoin(url, facts["image"]) if facts["image"] else ""
    return squeeze("".join(reader.text)), {key: value for key, value in facts.items() if value}


def find_recipe(data):
    if isinstance(data, list):
        return next((found for one in data if (found := find_recipe(one))), None)
    if not isinstance(data, dict):
        return None
    kinds = data.get("@type", "")
    if "Recipe" in (kinds if isinstance(kinds, list) else [kinds]):
        return data
    return next((found for one in data.values() if isinstance(one, (dict, list)) and (found := find_recipe(one))), None)


def strings(value):
    """Every text in there, flat: a step can be a text, a HowToStep, or a section full of them."""
    if isinstance(value, list):
        return [text for one in value for text in strings(one)]
    if isinstance(value, dict):
        for key in ("itemListElement", "text", "name", "url", "@id"):
            if value.get(key):
                return strings(value[key])
        return []
    text = " ".join(re.sub(r"<[^>]+>", " ", str(value)).split()) if value is not None else ""
    return [text] if text else []


def told(recipe):
    """What the page says about its recipe, in one shape for both kinds of data."""
    def one(key):
        return next(iter(strings(recipe.get(key))), "")

    def words(key):
        return ", ".join(dict.fromkeys(word for word in strings(recipe.get(key)) if not word.startswith("http")))

    image = recipe.get("image")
    image = image[0] if isinstance(image, list) and image else image
    image = (image.get("url") or image.get("contentUrl") or "") if isinstance(image, dict) else image
    nutrition = recipe.get("nutrition")
    nutrition = nutrition[0] if isinstance(nutrition, list) and nutrition else nutrition
    ingredients = [line for line in strings(recipe.get("recipeIngredient") or recipe.get("ingredients"))]
    return {key: value for key, value in {
        "name": one("name"), "author": one("author"), "image": next(iter(strings(image)), ""),
        "prep": span(one("prepTime")), "cook": span(one("cookTime")), "total": span(one("totalTime")),
        "yield": max(strings(recipe.get("recipeYield")), key=len, default=""), "cuisine": words("recipeCuisine"), "category": words("recipeCategory"),
        "keywords": words("keywords"), "diet": words("suitableForDiet"),
        "calories": next(iter(strings(nutrition.get("calories"))), "") if isinstance(nutrition, dict) else "",
        "ingredients": ingredients, "steps": strings(recipe.get("recipeInstructions")),
    }.items() if value}


def span(value):
    """PT1H30M as "1 h 30 min"."""
    found = re.fullmatch(r"P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:[\d.]+S)?)?", value.strip().upper())
    if not found:
        return ""
    days, hours, minutes = (int(part or 0) for part in found.groups())
    minutes += 60 * (hours + 24 * days)
    return " ".join(part for part in (f"{minutes // 60} h" if minutes >= 60 else "", f"{minutes % 60} min" if minutes % 60 else "") if part)
