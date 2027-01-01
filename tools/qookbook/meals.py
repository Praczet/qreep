"""The meals on the Logseq page `Meals`. Planned ones are tasks, and ticked off they are the history:

    - TODO Cook [[Beef goulash]] for dinner, 2×
      SCHEDULED: <2027-01-04 Mon>
    - DONE Eat [[Beef goulash]] for lunch ★★★★ less salt
      SCHEDULED: <2027-01-05 Tue>

Eat is what was left of it, so nobody has to buy it again. Whatever else is on the page stays as it is.
`key` stays the same when it is cooked or rated. A meal is {"key", "done", "cook", "title", "page", "day", "meal", "amount", "stars", "note"}.
"""

import datetime
import re

from recipe_source import RecipeError

PAGE = "Meals"
MEALS = ("breakfast", "lunch", "dinner")
AMOUNT = r"for \d+|[\d½⅓⅔¼¾⅛]+×"
# A task written by hand may leave out which meal: that is dinner.
HEAD = re.compile(rf"(?P<in>[ \t]*)- (?P<state>TODO|LATER|WAITING|WAIT|DOING|NOW|IN-PROGRESS|DONE) (?P<what>(?P<verb>Cook|Eat) \[\[(?P<title>[^\[\]]+)\]\]"
                  rf"(?: for (?P<meal>{'|'.join(MEALS)}))?(?:, (?P<amount>{AMOUNT}))?)(?P<rest>.*)$")
DAY = re.compile(r"\s+SCHEDULED: <(\d{4}-\d\d-\d\d)\b")


def blocks(lines):
    """[(first line, the one after the last, match, day)] of every meal, without what hangs below it."""
    found = []
    for at, line in enumerate(lines):
        if not (head := HEAD.match(line)):
            continue
        end = next((i for i in range(at + 1, len(lines)) if re.match(r"\s*- |\s*-$", lines[i])), len(lines))
        day = next((said[1] for own in lines[at + 1:end] if (said := DAY.match(own))), "")
        try:
            datetime.date.fromisoformat(day)
        except ValueError:
            continue
        found.append((at, end, head, day))
    return found


def key_of(head, day):
    return f"{head['what']} {day}"


def read(text, recipes=()):
    """`recipes` are those of the shelf: they say which page a meal is."""
    pages = {}
    for one in recipes:
        if not one["draft"]:
            for name in (*one["alias"].split(","), one["page"], one["title"]):
                pages[name.strip().lower()] = one["page"]
    meals = []
    for _at, _end, head, day in blocks(text.split("\n")):
        said = re.match(r"\s*(★*)[☆\s]*(.*)$", head["rest"])
        meals.append({"key": key_of(head, day), "done": head["state"] == "DONE", "cook": head["verb"] == "Cook", "title": head["title"],
                      "page": pages.get(head["title"].strip().lower(), ""), "day": day, "meal": head["meal"] or "dinner", "amount": head["amount"] or "",
                      "stars": min(5, len(said[1])), "note": said[2].strip()})
    return sorted(meals, key=lambda one: (one["day"], MEALS.index(one["meal"])))


def checked(lines, title, verb, day, meal):
    """The day as a date, when this dish can stand there."""
    if meal not in MEALS:
        raise RecipeError(f"{meal!r} is not a meal. It has to be breakfast, lunch or dinner.")
    try:
        date = datetime.date.fromisoformat(day)
    except ValueError:
        raise RecipeError(f"{day!r} is not a day. It has to be like 2027-01-04.") from None
    for _at, _end, head, other in blocks(lines):
        if (other, head["meal"] or "dinner", head["title"], head["verb"]) == (day, meal, title, verb):
            raise RecipeError(f"{title} is planned for that {meal} already, so nothing was changed. For more people take it out with Delete and plan it again with +.")
    return date


def inserted(lines, new, day, meal):
    """The page with this block between the days before and after it."""
    place = (day, MEALS.index(meal))
    at = next((first for first, _end, head, other in blocks(lines) if not head["in"] and (other, MEALS.index(head["meal"] or "dinner")) > place), None)
    if at is None:
        # Logseq leaves an empty bullet at the end.
        while lines and lines[-1].strip() in ("", "-"):
            lines = lines[:-1]
        at = len(lines)
    return "\n".join(lines[:at] + new + lines[at:]).rstrip("\n") + "\n"


def plan(text, title, day, meal, amount="", left=False):
    """The page with one meal more."""
    title, verb = title.strip(), "Eat" if left else "Cook"
    if not title or re.search(r"[\[\]\n]", title):
        raise RecipeError(f"Logseq cannot link to a page with the name {title!r}, so the meal was not planned.")
    if amount and not re.fullmatch(AMOUNT, amount):
        raise RecipeError(f"{amount!r} is not an amount. It has to be like 'for 6' or '2×'.")
    lines = text.rstrip("\n").split("\n")
    date = checked(lines, title, verb, day, meal)
    return inserted(lines, [f"- TODO {verb} [[{title}]] for {meal}{', ' + amount if amount else ''}", f"  SCHEDULED: <{date} {date:%a}>"], day, meal)


def move(text, key, day, meal):
    """The same meal on another day, with everything that is written at it."""
    lines = text.rstrip("\n").split("\n")
    at, end, head, _day = the(lines, key)
    date = checked(lines, head["title"], head["verb"], day, meal)
    # What hangs below it comes along.
    while end < len(lines) and (not lines[end].strip() or len(re.match(r"\s*", lines[end])[0]) > len(head["in"])):
        end += 1
    amount = f", {head['amount']}" if head["amount"] else ""
    own = [f"{head['in']}- {head['state']} {head['verb']} [[{head['title']}]] for {meal}{amount}{head['rest']}"]
    own += [re.sub(r"<[^>]*>", f"<{date} {date:%a}>", line, count=1) if DAY.match(line) else line for line in lines[at + 1:end]]
    if head["in"]:
        # Somebody put it under something, so it stays there.
        return "\n".join(lines[:at] + own + lines[end:]) + "\n"
    return inserted(lines[:at] + lines[end:], own, day, meal)


def the(lines, key):
    found = next((one for one in blocks(lines) if key_of(one[2], one[3]) == key), None)
    if not found:
        raise RecipeError(f"The page {PAGE} was changed meanwhile, and this meal is not there any more. Nothing was done; look again.")
    return found


def change(text, key, action, stars=0, note=None):
    """`action` is unplan, cooked, uncooked, or rate, which is cooked too. Without a note, rate keeps the one that is there."""
    lines = text.split("\n")
    at, end, head, _day = the(lines, key)
    if action == "unplan":
        if head["state"] == "DONE":
            raise RecipeError(f"{head['title']} is cooked, so it is history and stays. Space says that it was not cooked; then it can go.")
        own = [line for line in lines[at + 1:end] if line.strip() and not DAY.match(line)]
        under = end < len(lines) and len(re.match(r"\s*", lines[end])[0]) > len(head["in"])
        if own or under or head["rest"].strip():
            raise RecipeError(f"You wrote something at {head['title']} on the page {PAGE}, so it was not taken out. Do it there, in Logseq.")
        return "\n".join(lines[:at] + lines[end:])
    state = ("TODO" if head["state"] == "DONE" else head["state"]) if action == "uncooked" else "DONE"
    rest = head["rest"]
    if action == "rate":
        note = re.sub(r"^\s*[★☆]*\s*", "", rest) if note is None else " ".join(note.split())
        rest = "".join(f" {part}" for part in ("★" * max(0, min(5, stars)), note) if part)
    lines[at] = f"{head['in']}- {state} {head['what']}{rest}"
    return "\n".join(lines)
