"""Search providers. Each takes words and returns candidates; none of them guesses.

A candidate: {title, authors, year, isbn, series, volume, subjects, cover, coverSource, work, editions}
"""
import difflib
import os
import re
import unicodedata

from . import BookError
from .web import fetch_json

FILLER = {"the", "a", "an", "of", "and", "by", "in", "to", "for", "book"}
SETS = re.compile(r"box(ed)? ?set|books? set|collection|omnibus|trilogy set|books? \d+ ?[-–] ?\d+|summary|study guide", re.I)
FIELDS = ("key,title,author_name,first_publish_year,cover_i,edition_count,subject,series_name,series_position,"
          "editions,editions.title,editions.isbn,editions.cover_i,editions.language")


def words(text):
    plain = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().lower().replace("'", "")
    found = re.findall(r"[a-z0-9]+", plain)
    return [word for word in found if word not in FILLER] or found


def likeness(one, other):
    return difflib.SequenceMatcher(None, one, other).ratio()


def fit(query, title, authors):
    """0 to 1: how much of the query is in this book, and how much of its title was asked for."""
    asked, name = words(query), words(title)
    people = words(" ".join(authors))
    if not asked or not name:
        return 0.0
    best = [max((likeness(word, other) for other in name + people), default=0) for word in asked]
    titled = [max(likeness(word, other) for other in asked) for word in name]
    found = sum(score if score >= 0.7 else 0 for score in best) / len(best)
    covered = sum(score if score >= 0.7 else 0 for score in titled) / len(titled)
    return found * (0.75 + 0.25 * covered)


def open_library(query, title="", author=""):
    params = {"limit": 12, "lang": "en", "fields": FIELDS}
    if title:
        params["title"] = title
        if author:
            params["author"] = author
    else:
        params["q"] = query
    found = []
    for doc in fetch_json("https://openlibrary.org/search.json", params).get("docs", []):
        if not doc.get("title") or not doc.get("author_name"):
            continue
        edition = ((doc.get("editions") or {}).get("docs") or [{}])[0]
        numbers = [number for number in edition.get("isbn") or [] if len(number) == 13] or edition.get("isbn") or [""]
        cover = edition.get("cover_i") or doc.get("cover_i")
        series, place = doc.get("series_name") or [], doc.get("series_position") or []
        found.append({
            "title": doc["title"], "authors": doc["author_name"][:4], "year": doc.get("first_publish_year"),
            "isbn": numbers[0], "series": series[0] if len(series) == 1 else "",
            "volume": place[0] if len(series) == 1 and len(place) == 1 else "",
            "subjects": (doc.get("subject") or [])[:40],
            "cover": f"https://covers.openlibrary.org/b/id/{cover}-L.jpg" if cover else "",
            "coverSource": f"https://openlibrary.org{doc['key']}" if cover else "",
            "work": doc["key"].rsplit("/", 1)[-1], "editions": doc.get("edition_count") or 1,
        })
    return found


def google_books(query, title="", author=""):
    """Only with a key of your own in GOOGLE_BOOKS_KEY; without one Google refuses."""
    key = os.environ.get("GOOGLE_BOOKS_KEY")
    if not key:
        return []
    asked = f'intitle:"{title}"' + (f' inauthor:"{author}"' if author else "") if title else query
    found = []
    for item in fetch_json("https://www.googleapis.com/books/v1/volumes", {"q": asked, "maxResults": 6, "key": key}).get("items", []):
        info = item.get("volumeInfo", {})
        if not info.get("title") or not info.get("authors"):
            continue
        numbers = {entry.get("type"): entry.get("identifier") for entry in info.get("industryIdentifiers", [])}
        cover = (info.get("imageLinks") or {}).get("thumbnail", "").replace("http://", "https://")
        found.append({
            # Its date is that of one edition, so it is not offered as the year of the book.
            "title": info["title"], "authors": info["authors"][:4], "year": None,
            "isbn": numbers.get("ISBN_13") or numbers.get("ISBN_10") or "", "series": "", "volume": "",
            "subjects": info.get("categories", []), "cover": cover, "coverSource": info.get("infoLink", "") if cover else "",
            "work": "", "editions": 1,
        })
    return found


PROVIDERS = [open_library, google_books]


def look(query, title="", author=""):
    """Every provider's candidates. One that fails is only a problem when all do."""
    found, problems = [], []
    for provider in PROVIDERS:
        try:
            found += provider(query, title, author)
        except BookError as problem:
            problems.append(str(problem))
    if not found and problems:
        raise BookError(" ".join(problems))
    return found


def rank(query, found, limit=5):
    best = {}
    for book in found:
        if SETS.search(book["title"]) and not SETS.search(query):
            continue
        score = fit(query, book["title"], book["authors"]) + min(book["editions"], 60) / 600
        key = (" ".join(words(book["title"])), " ".join(words(book["authors"][0])))
        if key not in best or score > best[key]["score"]:
            best[key] = {**book, "score": round(score, 3)}
    return sorted(best.values(), key=lambda book: -book["score"])[:limit]
