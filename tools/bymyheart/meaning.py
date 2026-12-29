"""What a word means in its sentence, from the offline dictionaries sdcv knows.

WordNet is short and clear and comes first; Wiktionary knows the words WordNet does not,
and which word a form belongs to (men -> man). guess() is instant and looks only at the
word before: "I want" is not "in want". choose() lets the local Ollama read the sentence
and pick. It only picks a number, so every meaning shown was written by a dictionary.
"""

import json
import os
import re
import shutil
import subprocess
import urllib.error
import urllib.request

OLLAMA = os.environ.get("QREEP_BYMYHEART_OLLAMA", "http://127.0.0.1:11434")
MODEL = os.environ.get("QREEP_BYMYHEART_MODEL", "qwen3:4b-instruct")
MOST = 16

# You know these, and a dictionary only makes them strange: "I" is iodine in WordNet.
SMALL = set("""a an the i you he she it we they me him her us them my your his its our their mine yours ours theirs
this that these those who whom whose which what where when why how there here and or but nor if then than so as because
while though although of to in on at by for with without from into onto upon out up down off over under about is am are was were
be been being do does did done doing has have had having can could will would shall should may might must not no yes oh
let such too very also just only even ever never one two three each every all both some any other another more most
myself yourself himself herself itself ourselves yourselves themselves""".split())

NAMES = {"n": "noun", "v": "verb", "vb": "verb", "a": "adjective", "adj": "adjective", "s": "adjective", "adv": "adverb",
         "prep": "preposition", "conj": "conjunction", "pron": "pronoun", "interj": "interjection", "intj": "interjection"}

BEFORE_VERB = set("to i you he she we they who can could will would shall should may might must do does did has have had".split())
BEFORE_NOUN = set("a an the my your his its our their this that these those no every each some any all of in on at by for with from into upon".split())
BEFORE_ADJECTIVE = set("is am are was were be been being so too very more most".split())
ENDINGS = [("ies", "y"), ("s", ""), ("es", ""), ("ied", "y"), ("ed", ""), ("d", ""), ("ing", ""), ("ing", "e")]


def senses(word):
    """Every meaning the dictionaries give: [{"pos", "text"}], without doubles."""
    word = re.sub(r"'s$|'$", "", word.replace("’", "'"))
    if not re.search(r"[A-Za-z]{2}", word) or re.search(r"[\d']", word) or word.lower() in SMALL:
        return []
    # The planet is under "Earth", the electrician's word under "earth".
    found = look_up(word.lower()) + look_up(word.capitalize())
    names = [name for name in dict.fromkeys(stems(found)) if name.lower() != word.lower()]
    for name in names[:3]:
        found += look_up(name)
    if not wordnet(found) and not wiktionary(found):
        # Wiktionary does not list every plain ending: cries, inventions.
        for ending, instead in ENDINGS:
            if word.lower().endswith(ending) and not wordnet(found):
                found += look_up(word.lower()[:-len(ending)] + instead)
    rows = []
    for row in wordnet(found) or wiktionary(found):
        if row not in rows:
            rows.append(row)
    return rows[:MOST]


def guess(rows, before):
    """The first meaning of the likeliest part of speech."""
    last = before.strip("\"“”‘’'(").replace("’", "'").lower()
    fits = []
    if re.search(r"[.!?,;:]$", before):
        pass
    elif last in BEFORE_VERB or re.search(r"(n't|'ll|'d|'ve)$", last):
        fits = ["verb"]
    elif last in BEFORE_ADJECTIVE or re.search(r"'(re|m)$", last):
        fits = ["adjective", "verb"]
    elif last in BEFORE_NOUN:
        fits = ["noun", "adjective"]
    for pos in fits:
        for row in rows:
            if row["pos"] == pos:
                return row
    return rows[0]


def choose(rows, word, sentence):
    """The meaning that fits the sentence, or None when nobody can say."""
    question = f'Sentence: {sentence}\n\nMeanings of "{word}":\n'
    question += "\n".join(f"{number}. {row['pos']}: {row['text']}" for number, row in enumerate(rows, 1))
    question += f'\n\nWhich meaning does "{word}" have in this sentence?'
    order = {
        "model": MODEL,
        "stream": False,
        "options": {"temperature": 0, "num_predict": 16, "num_ctx": 4096},
        "format": {"type": "object", "properties": {"meaning": {"type": "integer"}}, "required": ["meaning"]},
        "messages": [
            {"role": "system", "content": "You choose which dictionary meaning a word has in a sentence. Answer with its number."},
            {"role": "user", "content": question},
        ],
    }
    request = urllib.request.Request(OLLAMA + "/api/chat", json.dumps(order).encode(), {"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=60) as answer:
            number = json.loads(json.load(answer)["message"]["content"])["meaning"]
    except (OSError, ValueError, KeyError, TypeError):
        return None
    return rows[number - 1] if isinstance(number, int) and 0 < number <= len(rows) else None


def look_up(word):
    """[(dictionary, its text)]"""
    if not shutil.which("sdcv"):
        return []
    try:
        answer = subprocess.run(["sdcv", "-n", "-j", "-e", "-0", "-1", "--", word], capture_output=True, text=True, timeout=4)
        return [(entry["dict"], entry["definition"]) for entry in json.loads(answer.stdout or "[]")]
    except (subprocess.TimeoutExpired, ValueError, KeyError):
        return []


def stems(entries):
    """The words this one is a form of."""
    found = []
    for name, text in entries:
        found += re.findall(r"^\s*See \{([^}]+)\}", text, re.M)
        if name.startswith("wikt"):
            found += re.findall(r"\((?:infl|inflection|plural|past|present|comparative|superlative)[a-z -]* of en ([\w'-]+)", text)
    return found


def wordnet(entries):
    """"n 1: a thing; "an example" [syn: {b}] 2: ...", one block for each headword."""
    mark = r"(?:^|\s)(?:(n|v|adj|adv|s)(?: \d+)?\s?|\d+): "
    rows = []
    for name, text in entries:
        if name != "WordNet":
            continue
        for block in re.split(r"\n\s*\n", text):
            body = " ".join(block.split())
            marks = list(re.finditer(mark, body))
            pos = ""
            for here, after in zip(marks, marks[1:] + [None]):
                pos = here.group(1) or pos
                sense = body[here.end():after.start() if after else len(body)]
                if pos:
                    rows += row(pos, re.sub(r"\[(syn|ant|also):[^\]]*\]", "", sense.split('; "')[0]))
    return rows


def wiktionary(entries):
    rows = []
    for name, text in entries:
        if not name.startswith("wikt"):
            continue
        pos = ""
        for line in text.splitlines():
            line = line.strip()
            if re.fullmatch(r"[a-z]+\.", line):
                pos = line[:-1]
            elif pos in NAMES:
                line = re.sub(r"\((?:lb|gloss|gl|q)\b[^)]*\)", "", re.sub(r"^\d+\s+", "", line))
                line = re.sub(r"\((?:l|m|w) en ([^)|]+)\)", r"\1", line).lstrip("# ")
                # What is still a template is not for reading.
                if not re.search(r"\([a-z][a-z -]* (?:en|of)\b|\((?:l|m|n-g|def|infl)\b|#", line):
                    rows += row(pos, line)
    return rows


def row(pos, sense):
    sense = " ".join(re.sub(r"[{}]", "", sense).split()).strip(" ;.")
    return [{"pos": NAMES[pos], "text": short(sense)}] if re.search(r"[A-Za-z]{2}", sense) else []


def short(sense, most=110):
    """Whole phrases only, as many as fit on a small card."""
    kept = ""
    for part in re.split(r"(?<=;) ", sense):
        if kept and len(kept) + len(part) > most:
            break
        kept = f"{kept} {part}".strip()
    kept = kept.rstrip(" ;")
    return kept if len(kept) <= most * 1.4 else kept[:most].rsplit(" ", 1)[0] + " …"
