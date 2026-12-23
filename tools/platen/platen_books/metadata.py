"""Checks a candidate's facts against Wikidata. What nobody knows stays empty."""
import time

from . import BookError
from .search import likeness, words
from .web import fetch_json

API = "https://www.wikidata.org/w/api.php"


def ask(**params):
    for wait in (0.7, 0):
        try:
            return fetch_json(API, {"format": "json", "maxlag": 5, **params}, timeout=8)
        except BookError:
            if not wait:
                raise
            time.sleep(wait)


def values(entity, claim):
    found = []
    for entry in entity.get("claims", {}).get(claim, []):
        value = entry.get("mainsnak", {}).get("datavalue", {}).get("value")
        if value is not None and entry.get("rank") != "deprecated":
            found.append((value, entry.get("qualifiers", {})))
    return found


def resolve(books):
    """Fills year, series, volume and genres in place, and says in `checked` whether that worked."""
    works = [book["work"] for book in books if book["work"]]
    for book in books:
        book["checked"], book["genres"] = False, []
    if not works:
        return books
    try:
        hits = ask(action="query", list="search", srlimit=20, srsearch="haswbstatement:" + "|".join(f"P648={work}" for work in works))["query"]["search"]
        wanted = [hit["title"] for hit in hits]
        entities = ask(action="wbgetentities", ids="|".join(wanted), props="claims")["entities"] if wanted else {}
        by_work = {value: entity for entity in entities.values() for value, _more in values(entity, "P648")}
        linked = {value["id"] for entity in entities.values() for claim in ("P179", "P136")
                  for value, _more in values(entity, claim) if isinstance(value, dict) and "id" in value}
        labels = {}
        if linked:
            named = ask(action="wbgetentities", ids="|".join(sorted(linked)[:50]), props="labels", languages="en")["entities"]
            labels = {key: entry.get("labels", {}).get("en", {}).get("value", "") for key, entry in named.items()}
    except (BookError, KeyError, TypeError):
        return books  # Open Library's facts are still there.
    for book in books:
        entity = by_work.get(book["work"], {})
        book["checked"] = bool(entity)
        years = [int(value["time"][1:5]) for value, _more in values(entity, "P577")
                 if value.get("time", "").startswith("+") and value.get("precision", 0) >= 9]
        if years:
            book["year"] = min(years)
        for value, more in values(entity, "P179"):
            name = labels.get(value.get("id"), "")
            place = [entry.get("datavalue", {}).get("value") for entry in more.get("P1545", [])]
            if name:
                same = book["series"] and likeness(" ".join(words(name)), " ".join(words(book["series"]))) > 0.6
                book["volume"] = str(place[0]) if place and place[0] else book["volume"] if same else ""
                book["series"] = name
                break
        book["genres"] = [labels[value["id"]] for value, _more in values(entity, "P136") if labels.get(value.get("id"))]
    return books
