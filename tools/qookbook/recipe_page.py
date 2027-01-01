"""The Logseq page of a recipe, and the recipe pages that are there already."""

import re

from platen_books.page import bare, header, one_line


def library(graph):
    """Every page with type:: recipe."""
    recipes = []
    for path in sorted((graph / "pages").glob("*.md")):
        try:
            text = path.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            continue
        facts = header(text)[0]
        if bare(facts.get("type", "")).lower() == "recipe":
            tags = re.search(r"^\s*tags:: *(.*)$", text, flags=re.M)
            recipes.append({"page": path.stem, "source": facts.get("source", ""), "tags": re.findall(r"#([^\s#,\[\]]+)", tags[1]) if tags else []})
    return recipes


def value(text):
    # A "::" in a sentence would turn it into a property.
    return one_line(text).replace("::", ":")


def build(recipe, found, cover, taken):
    """(properties, text). `taken` says if a name is a page already."""
    facts = found["facts"]
    other = value(recipe["original_title"]).strip(" .")
    if other.lower() == value(recipe["title"]).lower() or "," in other or taken(other):
        other = ""
    top = [("type", "recipe"), ("title", value(recipe["title"])), ("alias", other), ("mealtime", listed(recipe["mealtime"])),
           ("serves", recipe["serves"]), ("makes", recipe["makes"]), ("time", facts.get("total") or recipe["total"]),
           ("hands-on", facts.get("prep") or recipe["hands_on"]), ("source", found["source"]), ("author", facts.get("author", "")),
           ("cover", f"![cover](../{cover})" if cover else "")]
    # What he may want to fill in himself stays there when it is empty.
    top = [f"{key}:: {value(said)}".rstrip() for key, said in top if value(said) or key in ("mealtime", "serves")]

    lines = ["- ## Ingredients"]
    for entry in recipe["ingredients"]:
        said = " ".join(part for part in (value(entry["amount"]), value(entry["name"])) if part)
        lines.append("\t- " + ", ".join(part for part in (said, value(entry["note"])) if part))
    lines.append("- ## Steps")
    lines += [f"\t- **{value(step['title']).rstrip('.')}.** {value(step['text'])}" for step in recipe["steps"]]
    lines += ["- ## Diagram", "\t- ```bymysoul"] + [f"\t  {line}".rstrip() for line in recipe["diagram"].split("\n")] + ["\t  ```"]
    if any(value(tip) for tip in recipe["tips"]):
        lines += ["- ## Good to know"] + [f"\t- {value(tip)}" for tip in recipe["tips"][:4] if value(tip)]
    lines += ["- ## My notes", "\t-", "- ## About"]
    tags = list(dict.fromkeys(["Recipes"] + [name for tag in recipe["tags"][:3] if (name := re.sub(r"[^\w-]", "", tag))]))
    about = [("taste", listed(recipe["taste"][:3])), ("kind", recipe["kind"]), ("main", recipe["main"]), ("cuisine", recipe["cuisine"]),
             ("effort", recipe["effort"]), ("equipment", listed(recipe["equipment"])), ("season", listed(recipe["season"])), ("keeps", recipe["keeps"]),
             ("diet", listed(recipe["diet"])), ("kcal", recipe["kcal"]), ("tags", " ".join("#" + tag for tag in tags))]
    lines += [f"  {key}:: {value(said)}" for key, said in about if value(said)]
    return "\n".join(top) + "\n", "\n".join(lines)


def listed(words):
    return ", ".join(dict.fromkeys(value(word) for word in words if value(word)))
