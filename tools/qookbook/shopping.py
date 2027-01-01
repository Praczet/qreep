"""The shopping lists on the Logseq page `Shopping`, one for each week of meals, and what is always at home:

    - At home: salt, pepper, olive oil
    - Shopping for 2 to 8 January 2027
      from:: 2027-01-02
    	- Vegetables and fruit
    		- TODO 1 kg beetroot
    		- DONE 2 onions
    	- Also
    		- TODO coffee

QookbookShopping.js adds the amounts up. Here a list is written anew with what was ticked off, and everything below
Also is yours and stays. So does the rest of the page.

read() is {"home": [names], "lists": {"2027-01-02": [{"text", "said", "count", "unit", "name", "done", "own"}]}}.
"""

import datetime
import re

import recipe_shelf
from recipe_source import RecipeError

PAGE = "Shopping"
OWN = "Also"
HOME = ["salt", "pepper", "sugar", "wheat flour", "olive oil", "oil", "lard", "vinegar", "sweet paprika", "hot paprika", "bay leaves", "allspice",
        "nutmeg", "cinnamon", "oregano", "baking powder", "baking soda"]
AT_HOME = re.compile(r"- At home: *(.*)$", re.I)
FROM = re.compile(r"\s+from:: *(\d{4}-\d\d-\d\d)\s*$")
THING = re.compile(r"(?P<in>[ \t]+)- (?P<state>TODO|LATER|DOING|NOW|WAITING|WAIT|IN-PROGRESS|DONE) (?P<text>.+?)\s*$")
BULLET = re.compile(r"(?P<in>[ \t]*)-(?: (?P<text>.*?))?\s*$")


def split(text):
    lines = text.rstrip("\n").split("\n")
    return [] if lines == [""] else lines


def blocks(lines):
    """[(first line, the one after the last)] of everything that is not below something else."""
    starts = [at for at, line in enumerate(lines) if re.match(r"-( |$)", line)]
    return list(zip(starts, starts[1:] + [len(lines)]))


def list_of(lines, day):
    """Where the list of that week is, or None."""
    for start, end in blocks(lines):
        if any((said := FROM.match(line)) and said[1] == day for line in lines[start + 1:end]):
            return start, end
    return None


def things(lines, start, end):
    """[(line, match, is it your own)]"""
    found, own, depth = [], False, None
    for at in range(start + 1, end):
        bullet = BULLET.match(lines[at])
        if not bullet:
            continue
        depth = bullet["in"] if depth is None else depth
        if bullet["in"] == depth:
            own = (bullet["text"] or "").strip().lower() == OWN.lower()
        if thing := THING.match(lines[at]):
            found.append((at, thing, own))
    return found


def read(text):
    lines = split(text)
    lists = {}
    for start, end in blocks(lines):
        day = next((said[1] for line in lines[start + 1:end] if (said := FROM.match(line))), "")
        if day:
            lists[day] = [{"text": thing["text"], "done": thing["state"] == "DONE", "own": own}
                          | {name: value for name, value in recipe_shelf.ingredient(thing["text"]).items() if name in ("said", "count", "unit", "name")}
                          for _at, thing, own in things(lines, start, end)]
    return {"home": home_of(lines), "lists": lists}


def home_of(lines):
    said = next((found[1] for line in lines if (found := AT_HOME.match(line))), None)
    return list(HOME) if said is None else [name.strip() for name in said.split(",") if name.strip()]


def write(text, day, title, groups):
    """`groups` is [[a part of the shop, [[what to buy, is it ticked off]]]]. What was ticked off in Logseq stays so."""
    try:
        datetime.date.fromisoformat(day)
    except ValueError:
        raise RecipeError(f"{day!r} is not a day. It has to be like 2027-01-02.") from None
    lines = split(text)
    place = list_of(lines, day)
    done, own = set(), []
    if place:
        mine = things(lines, *place)
        done = {thing["text"] for _at, thing, is_own in mine if thing["state"] == "DONE" and not is_own}
        own = own_lines(lines, *place)
    new = [f"- Shopping for {one_line(title)}", f"  from:: {day}"]
    for name, wanted in groups:
        new.append(f"\t- {one_line(name)}")
        new += [f"\t\t- {'DONE' if is_done or one_line(item) in done else 'TODO'} {one_line(item)}" for item, is_done in wanted]
    new += own
    if not place:
        # The newest one first.
        first = next((start for start, end in blocks(lines) if any(FROM.match(line) for line in lines[start + 1:end])), None)
        if first is None:
            while lines and lines[-1].strip() in ("", "-"):
                lines = lines[:-1]
            first = len(lines)
        place = first, first
    return whole(lines[:place[0]] + new + lines[place[1]:])


def own_lines(lines, start, end):
    """The heading Also and all that hangs below it, as it is."""
    depth = next((found["in"] for line in lines[start + 1:end] if (found := BULLET.match(line))), "")
    kept, keeps = [], False
    for line in lines[start + 1:end]:
        bullet = BULLET.match(line)
        if bullet and bullet["in"] == depth:
            keeps = (bullet["text"] or "").strip().lower() == OWN.lower()
        if keeps:
            kept.append(line)
    while kept and not kept[-1].strip():
        kept.pop()
    return kept


def tick(text, day, item, done):
    lines = split(text)
    at, thing, _own = the(lines, day, item)
    lines[at] = f"{thing['in']}- {'DONE' if done else 'TODO'} {thing['text']}"
    return whole(lines)


def add(text, day, item):
    """Something that no recipe needs, such as coffee."""
    item = one_line(item)
    if not item:
        raise RecipeError("There was nothing to put on the list. Type what you need, such as coffee.")
    lines = split(text)
    start, end = saved(lines, day)
    if any(thing["text"].lower() == item.lower() for _at, thing, _own in things(lines, start, end)):
        raise RecipeError(f"{item} is on the list already, so nothing was changed.")
    own = own_lines(lines, start, end)
    while lines[end - 1].strip() == "":
        end -= 1
    if not own:
        return whole(lines[:end] + [f"\t- {OWN}", f"\t\t- TODO {item}"] + lines[end:])
    # Also may not be the last one, when somebody moved it.
    at = next(i for i in range(start + 1, end) if lines[i:i + len(own)] == own) + len(own)
    return whole(lines[:at] + [f"\t\t- TODO {item}"] + lines[at:])


def drop(text, day, item):
    lines = split(text)
    at, thing, own = the(lines, day, item)
    if not own:
        raise RecipeError(f"{item} is needed for a recipe, so it stays. Tick it off, or say with H that it is always at home.")
    end = at + 1
    while end < len(lines) and len(re.match(r"\s*", lines[end])[0]) > len(thing["in"]) and lines[end].strip():
        end += 1
    return whole(lines[:at] + lines[end:])


def home(text, item, is_there):
    """Always at home, or not any more. `item` is a name from the list, as it stands there, when it goes."""
    item = one_line(item.replace(",", " "))
    lines = split(text)
    names = [name for name in home_of(lines) if name.lower() != item.lower()] + ([item] if is_there and item else [])
    line = f"- At home: {', '.join(names)}"
    at = next((i for i, one in enumerate(lines) if AT_HOME.match(one)), None)
    if at is not None:
        lines[at] = line
        return whole(lines)
    # Behind the properties of the page, if it has some.
    first = next((start for start, _end in blocks(lines)), len(lines))
    return whole(lines[:first] + [line] + lines[first:])


def saved(lines, day):
    place = list_of(lines, day)
    if not place:
        raise RecipeError(f"The page {PAGE} has no list for that week any more. Nothing was done; Ctrl+S writes it again.")
    return place


def the(lines, day, item):
    found = next((one for one in things(lines, *saved(lines, day)) if one[1]["text"] == item), None)
    if not found:
        raise RecipeError(f"The page {PAGE} was changed meanwhile, and {item} is not on this list any more. Nothing was done; Ctrl+S writes the list again.")
    return found


def one_line(text):
    return " ".join(str(text).split())[:200]


def whole(lines):
    return "\n".join(lines).rstrip("\n") + "\n"
