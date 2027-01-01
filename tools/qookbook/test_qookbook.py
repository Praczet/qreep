#!/usr/bin/env python3
"""Tests for the qookbook tool: made-up pages, a throwaway graph, no web and no AI."""

import argparse
import copy
import importlib.machinery
import importlib.util
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.dont_write_bytecode = True
TOOL = Path(__file__).with_name("qookbook")
loader = importlib.machinery.SourceFileLoader("qookbook", str(TOOL))
tool = importlib.util.module_from_spec(importlib.util.spec_from_loader("qookbook", loader))
loader.exec_module(tool)
ai, source, page = tool.recipe_ai, tool.recipe_source, tool.recipe_page

DATA = {"@context": "https://schema.org", "@graph": [{"@type": "WebPage"}, {
    "@type": ["Recipe", "NewsArticle"], "name": "Zupa", "author": [{"@type": "Person", "name": "Ann"}], "image": [{"url": "/soup.jpg"}],
    "prepTime": "PT10M", "totalTime": "PT1H30M", "recipeYield": ["4", "4 porcje"], "nutrition": {"calories": "90 kcal"},
    "recipeIngredient": ["500 g ziemniaków", "2 cebule", "sól"],
    "recipeInstructions": [{"@type": "HowToSection", "name": "A", "itemListElement": [{"@type": "HowToStep", "text": "Obierz <b>ziemniaki</b>."}]}]}]}
STORY = "Gotuj ziemniaki z cebulą przez 20 minut, aż będą miękkie, potem dodaj sól i podawaj gorącą zupę z chlebem dla całej rodziny. "
HTML = f"""<html><head><title>x</title><script type="application/ld+json">{json.dumps(DATA)}</script></head>
<body><nav>Menu</nav><p>{STORY}</p><ul><li>500 g ziemniaków</li><li>2 cebule</li><li>sól</li></ul><script>var no = 1;</script></body></html>"""
MICRO = """<div itemscope itemtype="https://schema.org/Recipe"><h1 itemprop="name">Herbata</h1><meta itemprop="totalTime" content="PT5M">
<div itemprop="author" itemscope itemtype="https://schema.org/Person"><span itemprop="name">Ola</span></div>
<img itemprop="image" src="t.jpg"><ul><li itemprop="recipeIngredient"><span>1 łyżka</span> <b>herbaty</b></li><li itemprop="recipeIngredient">woda</li></ul></div>
<div itemscope itemtype="https://schema.org/Person"><span itemprop="name">Nobody</span></div>"""
ANSWER = {
    "is_recipe": True, "title": "Potato soup", "original_title": "Zupa", "mealtime": ["lunch", "dinner"], "serves": "4", "makes": "", "total": "9 h", "hands_on": "9 h",
    "ingredients": [{"amount": "500 g", "name": "potatoes", "note": "", "line": "500 g ziemniaków"}, {"amount": "2", "name": "onions", "note": "about 200 g", "line": "2 cebule"},
                    {"amount": "", "name": "salt", "note": "to taste", "line": "sól"}],
    "steps": [{"title": "Peel.", "text": "Peel the potatoes::now."}, {"title": "Cook", "text": "Cook for 20 min."}, {"title": "Salt", "text": "Salt it."}],
    "diagram": "```\nlane Board\npeel: [Peel the potatoes]\nlane Pot\ncook: [Cook | 20 min]\n\npeel -> cook -> (Serve)\n```", "tips": ["With bread."],
    "taste": ["salty"], "kind": "soup", "main": "potatoes", "cuisine": "Polish", "effort": "easy", "equipment": ["pot"], "season": [], "keeps": "",
    "kcal": "", "diet": [], "tags": ["Cheap", "#Kids"]}
JPEG = b"\xff\xd8\xff" + b"0" * 2000


def pdf(text):
    """The smallest PDF with a text in it."""
    stream = f"BT /F1 12 Tf 20 700 Td ({text}) Tj ET"
    parts = ["<</Type/Catalog/Pages 2 0 R>>", "<</Type/Pages/Kids[3 0 R]/Count 1>>",
             "<</Type/Page/Parent 2 0 R/MediaBox[0 0 2000 800]/Contents 4 0 R/Resources<</Font<</F1 5 0 R>>>>>>",
             f"<</Length {len(stream)}>>stream\n{stream}\nendstream", "<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>"]
    made, places = "%PDF-1.4\n", []
    for number, part in enumerate(parts, 1):
        places.append(len(made))
        made += f"{number} 0 obj{part}endobj\n"
    table = "".join(f"{place:010} 00000 n \n" for place in places)
    return (made + f"xref\n0 6\n0000000000 65535 f \n{table}trailer<</Size 6/Root 1 0 R>>\nstartxref\n{len(made)}\n%%EOF").encode()


class Reading(unittest.TestCase):
    def test_json_ld_is_copied(self):
        text, facts = source.page(HTML, "https://x.pl/a/zupa")
        self.assertEqual((facts["name"], facts["author"], facts["image"]), ("Zupa", "Ann", "https://x.pl/soup.jpg"))
        self.assertEqual((facts["prep"], facts["total"], facts["yield"], facts["calories"]), ("10 min", "1 h 30 min", "4 porcje", "90 kcal"))
        self.assertEqual((facts["ingredients"], facts["steps"]), (["500 g ziemniaków", "2 cebule", "sól"], ["Obierz ziemniaki ."]))
        self.assertIn("2 cebule\nsól", text)
        self.assertNotIn("Menu", text)
        self.assertNotIn("var no", text)

    def test_microdata_is_copied(self):
        facts = source.page(MICRO, "https://x.pl/a/")[1]
        self.assertEqual(facts, {"name": "Herbata", "author": "Ola", "image": "https://x.pl/a/t.jpg", "total": "5 min", "ingredients": ["1 łyżka herbaty", "woda"]})

    def test_a_broken_page_is_only_text(self):
        text, facts = source.page('<script type="application/ld+json">{no</script><p>One<p>Two</div></b>', "https://x.pl")
        self.assertEqual((text, facts), ("One\nTwo", {}))

    def test_times(self):
        said = [source.span(one) for one in ("PT165M", "P0DT2H", "PT0M", "PT45M0S", "P1DT1H", "soon", "")]
        self.assertEqual(said, ["2 h 45 min", "2 h", "", "45 min", "25 h", "", ""])

    def test_links_lose_where_you_came_from(self):
        self.assertEqual(source.tidy("https://x.pl/a?utm_source=n&id=3&fbclid=9#top"), "https://x.pl/a?id=3")

    def test_a_long_story_is_cut_around_the_recipe(self):
        text = source.shorten("story " * 5000 + "500 g ziemniaków" + " more" * 5000, {"ingredients": ["500 g ziemniaków"]})
        self.assertEqual(len(text), source.LETTERS)
        self.assertIn("500 g ziemniaków", text)

    def test_what_cannot_be_read_says_why(self):
        with tempfile.TemporaryDirectory() as folder:
            scan, good = Path(folder, "scan.pdf"), Path(folder, "good soup.pdf")
            scan.write_bytes(pdf(""))
            good.write_bytes(pdf("Cook 500 g potatoes and 2 onions in a big pot for 20 minutes until they are soft then add salt and serve it hot with bread"))
            for given, why in ((str(scan), "scan"), ("/nowhere.pdf", "no file"), ("ftp://x/y", "https://"), ("", "no file")):
                with self.assertRaisesRegex(source.RecipeError, why):
                    source.read(given)
            self.assertIn("500 g potatoes", source.read(str(good))["text"])
            self.assertIn("500 g potatoes", source.read("file://" + str(good).replace(" ", "%20"))["text"])


    def test_what_somebody_pastes(self):
        for given, wanted in {
            " https://x.pl/a \n": ("link", "https://x.pl/a"),
            "Look at this! https://x.pl/a.": ("link", "https://x.pl/a"),
            "https://x.pl/a_(b)": ("link", "https://x.pl/a_(b)"),
            "'~/My soup.pdf'": ("file", "~/My soup.pdf"),
            "file:///a%20b.pdf": ("file", "file:///a%20b.pdf"),
            "Soup\n2 onions": ("text", "Soup\n2 onions"),
            STORY: ("text", STORY.strip()),
            STORY + "From https://x.pl": ("text", STORY + "From https://x.pl"),
        }.items():
            self.assertEqual(source.kind_of(given), wanted)
        self.assertEqual(source.read("Zupa\r\n\r\n" + STORY), {"source": "", "host": "The pasted text", "text": "Zupa\n" + STORY.strip(), "facts": {}})
        with self.assertRaisesRegex(source.RecipeError, "only 3 words"):
            source.read("Soup\n2 onions")


class Shelf(unittest.TestCase):
    def test_amounts(self):
        def read(text):
            one = tool.recipe_shelf.ingredient(text)
            return one["count"], one["to"], one["unit"], one["said"], one["name"], one["note"]

        for text, wanted in {
            "1 kg beef for stewing: shoulder or chuck": (1, None, "kg", "1 kg", "beef for stewing", "shoulder or chuck"),
            "1 big onion, about 200 g": (1, None, "big", "1 big", "onion", "about 200 g"),
            "1 level tbsp wheat flour, can be left out": (1, None, "level tbsp", "1 level tbsp", "wheat flour", "can be left out"),
            "1 pinch of salt": (1, None, "pinch", "1 pinch", "salt", ""),
            "2 heaped tsp cocoa": (2, None, "heaped tsp", "2 heaped tsp", "cocoa", ""),
            "1 level surface": (1, None, "", "1", "level surface", ""),
            "4 cloves of garlic": (4, None, "cloves", "4 cloves", "garlic", ""),
            "1½ tsp salt": (1.5, None, "tsp", "1½ tsp", "salt", ""),
            "1 1/2 tsp salt": (1.5, None, "tsp", "1 1/2 tsp", "salt", ""),
            "0,5 l milk (cold)": (0.5, None, "l", "0,5 l", "milk", "cold"),
            "2-3 eggs": (2, 3, "", "2-3", "eggs", ""),
            "2 large eggs": (2, None, "large", "2 large", "eggs", ""),
            "3 limes": (3, None, "", "3", "limes", ""),
            "a pinch of nutmeg": (None, None, "", "a pinch", "nutmeg", ""),
            "? pepper": (None, None, "", "?", "pepper", ""),
            "salt, to taste": (None, None, "", "", "salt", "to taste"),
            "7UP": (None, None, "", "", "7UP", ""),
        }.items():
            self.assertEqual(read(text), wanted, text)

    def test_times(self):
        self.assertEqual([tool.recipe_shelf.minutes(text) for text in ("1 h 20 min", "45 min", "1.5 h", "a while", "")], [80, 45, 90, 0, 0])


class Meals(unittest.TestCase):
    PAGE = ("- Ideas\n\t- soup\n- DONE Cook [[Goulash]] for dinner ★★★ less salt\n  SCHEDULED: <2026-12-12 Sat>\n  :LOGBOOK:\n  CLOCK: [2026-12-12 Sat 18:00:00]\n  :END:\n"
            "- TODO Cook [[Tea]]\n  SCHEDULED: <2027-01-05 Tue>\n- TODO Cook the books\n  SCHEDULED: <2027-01-06 Wed>\n- TODO Cook [[Goulash]] for lunch\n")

    def test_reading(self):
        recipes = [{"page": "Beef goulash", "title": "Beef goulash", "alias": "Gulasz, goulash", "draft": False}, {"page": "Tea", "title": "Tea", "alias": "", "draft": True}]
        goulash, tea = tool.meals.read(self.PAGE, recipes)
        self.assertEqual(goulash, {"key": "Cook [[Goulash]] for dinner 2026-12-12", "done": True, "cook": True, "title": "Goulash", "page": "Beef goulash",
                                   "day": "2026-12-12", "meal": "dinner", "amount": "", "stars": 3, "note": "less salt"})
        # By hand, without the meal; and a draft is no page.
        self.assertEqual((tea["done"], tea["day"], tea["meal"], tea["page"]), (False, "2027-01-05", "dinner", ""))

    def test_planning_keeps_the_order_and_the_rest(self):
        text = tool.meals.plan(self.PAGE, "Goulash", "2027-01-05", "lunch", "2×")
        self.assertEqual(text, self.PAGE.replace("- TODO Cook [[Tea]]", "- TODO Cook [[Goulash]] for lunch, 2×\n  SCHEDULED: <2027-01-05 Tue>\n- TODO Cook [[Tea]]"))
        text = tool.meals.plan(self.PAGE, "Goulash", "2027-02-01", "breakfast", "for 6", True)
        self.assertEqual(text, self.PAGE + "- TODO Eat [[Goulash]] for breakfast, for 6\n  SCHEDULED: <2027-02-01 Mon>\n")
        last = tool.meals.read(text)[-1]
        self.assertEqual((last["cook"], last["amount"], last["meal"]), (False, "for 6", "breakfast"))
        # Another dish for the same meal stands behind the first one, and the same one does not come twice.
        text = tool.meals.plan(self.PAGE, "Salad", "2027-01-05", "dinner")
        self.assertEqual([one["title"] for one in tool.meals.read(text)], ["Goulash", "Tea", "Salad"])
        with self.assertRaisesRegex(source.RecipeError, "planned for that dinner already"):
            tool.meals.plan(text, "Salad", "2027-01-05", "dinner", "2×")
        for empty in ("", "-", "-\n"):
            self.assertEqual(tool.meals.plan(empty, "Tea", "2027-01-05", "dinner"), "- TODO Cook [[Tea]] for dinner\n  SCHEDULED: <2027-01-05 Tue>\n")
        for wrong in (("T]]", "2027-01-05", "dinner"), ("Tea", "2027-02-30", "dinner"), ("Tea", "2027-01-05", "brunch"), ("Tea", "2027-01-05", "dinner", "a lot")):
            with self.assertRaises(source.RecipeError):
                tool.meals.plan("", *wrong)

    def test_moving_takes_everything_along(self):
        text = self.PAGE.replace("Cook [[Tea]]\n  SCHEDULED: <2027-01-05 Tue>\n", "Cook [[Tea]], 2× so far\n  SCHEDULED: <2027-01-05 Tue 18:00>\n\t- with lemon\n\t\t- a lot\n")
        tea = tool.meals.read(text)[1]["key"]
        moved = tool.meals.move(text, tea, "2026-12-01", "lunch")
        self.assertEqual(moved, "- Ideas\n\t- soup\n- TODO Cook [[Tea]] for lunch, 2× so far\n  SCHEDULED: <2026-12-01 Tue>\n\t- with lemon\n\t\t- a lot\n"
                         + self.PAGE[len("- Ideas\n\t- soup\n"):].replace("- TODO Cook [[Tea]]\n  SCHEDULED: <2027-01-05 Tue>\n", ""))
        # There and back again, only now it says which meal it is.
        tea = tool.meals.read(moved)[0]["key"]
        back = tool.meals.move(moved, tea, "2027-01-05", "dinner")
        self.assertEqual([(one["title"], one["day"]) for one in tool.meals.read(back)], [("Goulash", "2026-12-12"), ("Tea", "2027-01-05")])
        self.assertTrue(back.endswith("for dinner, 2× so far\n  SCHEDULED: <2027-01-05 Tue>\n\t- with lemon\n\t\t- a lot\n"))
        with self.assertRaisesRegex(source.RecipeError, "planned for that dinner already"):
            tool.meals.move(tool.meals.plan(back, "Tea", "2027-01-07", "dinner"), tool.meals.read(back)[1]["key"], "2027-01-07", "dinner")
        nested = "- This week\n\t- TODO Cook [[Tea]] for lunch\n\t  SCHEDULED: <2027-01-05 Tue>\n\t- x\n"
        self.assertEqual(tool.meals.move(nested, "Cook [[Tea]] for lunch 2027-01-05", "2027-01-06", "dinner"),
                         "- This week\n\t- TODO Cook [[Tea]] for dinner\n\t  SCHEDULED: <2027-01-06 Wed>\n\t- x\n")

    def test_cooked_and_how_it_was(self):
        tea = tool.meals.read(self.PAGE)[1]["key"]
        text = tool.meals.change(self.PAGE, tea, "cooked")
        self.assertEqual(text, self.PAGE.replace("TODO Cook [[Tea]]", "DONE Cook [[Tea]]"))
        # Twice is not back again.
        self.assertEqual(tool.meals.change(text, tea, "cooked"), text)
        self.assertEqual(tool.meals.change(text, tea, "uncooked"), self.PAGE)
        self.assertEqual(tool.meals.change(self.PAGE, tea, "uncooked"), self.PAGE)
        self.assertIn("- DONE Cook [[Tea]] ★★★★\n", tool.meals.change(self.PAGE, tea, "rate", 4))
        goulash = tool.meals.read(self.PAGE)[0]["key"]
        self.assertIn("- DONE Cook [[Goulash]] for dinner ★★★★★ less salt\n", tool.meals.change(self.PAGE, goulash, "rate", 9))
        for stars, note, wanted in ((4, " more\n red  pepper ", " ★★★★ more red pepper"), (0, "2 tbsp less flour", " 2 tbsp less flour"), (2, "", " ★★"), (0, "", "")):
            text = tool.meals.change(self.PAGE, goulash, "rate", stars, note)
            self.assertIn(f"- DONE Cook [[Goulash]] for dinner{wanted}\n  SCHEDULED", text)
            one = tool.meals.read(text)[0]
            self.assertEqual((one["key"], one["stars"], one["note"]), (goulash, stars, " ".join(note.split())))

    def test_only_a_bare_plan_can_go(self):
        goulash, tea = (one["key"] for one in tool.meals.read(self.PAGE))
        self.assertEqual(tool.meals.change(self.PAGE, tea, "unplan"), self.PAGE.replace("- TODO Cook [[Tea]]\n  SCHEDULED: <2027-01-05 Tue>\n", ""))
        for text, key, why in ((self.PAGE, goulash, "history"), (self.PAGE, tea + "x", "changed meanwhile"),
                               (self.PAGE.replace("Tue>\n", "Tue>\n\t- with lemon\n"), tea, "You wrote something"),
                               (self.PAGE.replace("Tue>\n", "Tue>\n  with lemon\n"), tea, "You wrote something")):
            with self.assertRaisesRegex(source.RecipeError, why):
                tool.meals.change(text, key, "unplan")


class Adding(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.base = Path(folder.name).resolve()
        for name in ("graph/pages", "graph/journals", "data"):
            (self.base / name).mkdir(parents=True)
        self.file = self.base / "soup.html"
        self.file.write_text(HTML.replace("/soup.jpg", "https://x.pl/soup.jpg"))
        self.asked = mock.Mock(side_effect=lambda *_args, **_more: copy.deepcopy(ANSWER))
        for patch in (mock.patch.dict(os.environ, {"PLATEN_LOGSEQ_DIR": str(self.base / "graph"), "PLATEN_DATA_DIR": str(self.base / "data")}),
                      mock.patch.dict(ai.writer.PROVIDERS, {"claude": self.asked}), mock.patch.object(tool.covers, "fetch", lambda url, timeout: JPEG)):
            patch.start()
            self.addCleanup(patch.stop)

    def add(self, path=None):
        return tool.add(argparse.Namespace(source=str(path or self.file), provider="claude", model=""))

    def draft(self, name):
        notes = tool.platen()
        return notes.load_note(notes.page_note_id(name))

    def test_a_page_becomes_a_draft_and_logseq_stays_as_it_is(self):
        answer = self.add()
        self.assertEqual((answer["page"], answer["created"], answer["notes"]), ("Potato soup", True, ["These numbers are not on the page, so they are converted or wrong: 200."]))
        self.assertEqual([path for path in (self.base / "graph").rglob("*") if path.is_file()], [])
        draft = self.draft("Potato soup")
        cover = draft["new"]["picture"]
        self.assertEqual(draft["new"]["top"], f"type:: recipe\ntitle:: Potato soup\nalias:: Zupa\nmealtime:: lunch, dinner\nserves:: 4\ntime:: 1 h 30 min\nhands-on:: 10 min\n"
                         f"source:: {self.file}\nauthor:: Ann\ncover:: ![cover](../{cover['to']})\n")
        self.assertEqual(Path(cover["from"]).read_bytes(), JPEG)
        self.assertEqual(draft["text"], "- ## Ingredients\n\t- 500 g potatoes\n\t- 2 onions, about 200 g\n\t- salt, to taste\n"
                         "- ## Steps\n\t- **Peel.** Peel the potatoes:now.\n\t- **Cook.** Cook for 20 min.\n\t- **Salt.** Salt it.\n"
                         "- ## Diagram\n\t- ```bymysoul\n\t  lane Board\n\t  peel: [Peel the potatoes]\n\t  lane Pot\n\t  cook: [Cook | 20 min]\n\n\t  peel -> cook -> (Serve)\n\t  ```\n"
                         "- ## Good to know\n\t- With bread.\n- ## My notes\n\t-\n"
                         "- ## About\n  taste:: salty\n  kind:: soup\n  main:: potatoes\n  cuisine:: Polish\n  effort:: easy\n  equipment:: pot\n  tags:: #Recipes #Cheap #Kids")

    def test_the_shelf_has_pages_and_drafts(self):
        self.add()
        (self.base / "graph/pages/Diary.md").write_text("- type:: recipe\n- private\n")
        (self.base / "graph/pages/Apple tea.md").write_text("type:: recipe\nmealtime:: Breakfast, dinner\ntime:: 5 min\nserves:: 2\n\n- ## Ingredients\n\t- 1 apple\n- ## Steps\n\t- Boil it.\n- ## My notes\n\t- Good.\n")
        tea, soup = tool.shelf_of(None)["recipes"]
        self.assertEqual((tea["title"], tea["draft"], tea["meals"], tea["minutes"], tea["serves"], tea["mine"], tea["diagram"], tea["cover"]),
                         ("Apple tea", False, ["breakfast", "dinner"], 5, "2", ["Good."], None, ""))
        self.assertEqual(tea["steps"], [{"title": "", "text": "Boil it."}])
        self.assertEqual((soup["title"], soup["draft"], soup["path"], soup["tips"], Path(soup["cover"]).read_bytes()), ("Potato soup", True, "", ["With bread."], JPEG))
        self.assertEqual([one["said"] + "|" + one["name"] for one in soup["ingredients"]], ["500 g|potatoes", "2|onions", "|salt"])
        # Peel belongs to the first step, Cook to the second, and Serve to none.
        self.assertEqual(soup["diagram"]["steps"], [0, 1, -1])
        for word in ("potatoes", "salty", "Kids", "Zupa", "Polish"):
            self.assertIn(word, soup["words"])

    def test_a_draft_is_saved_from_the_shelf(self):
        self.add()
        soup, = tool.shelf_of(None)["recipes"]
        self.assertEqual((soup["draft"], soup["look"]), (True, ["These numbers are not on the page, so they are converted or wrong: 200."]))
        saved, = tool.save(argparse.Namespace(source=soup["page"]))["recipes"]
        self.assertEqual((saved["draft"], saved["look"], saved["page"]), (False, [], "Potato soup"))
        self.assertEqual(Path(saved["cover"]).read_bytes(), JPEG)
        self.assertTrue(Path(saved["cover"]).is_relative_to(self.base / "graph/assets/recipes"))
        text = (self.base / "graph/pages/Potato soup.md").read_text()
        self.assertTrue(text.startswith("type:: recipe\ntitle:: Potato soup\n"))
        with self.assertRaisesRegex(source.RecipeError, "no draft Potato soup any more"):
            tool.save(argparse.Namespace(source="Potato soup"))
        self.assertEqual((self.base / "graph/pages/Potato soup.md").read_text(), text)

    def test_a_page_made_meanwhile_is_left_alone(self):
        self.add()
        (self.base / "graph/pages/Potato soup.md").write_text("- my own\n")
        with self.assertRaisesRegex(source.RecipeError, "made in the meantime, so nothing was written"):
            tool.save(argparse.Namespace(source="Potato soup"))
        self.assertEqual((self.base / "graph/pages/Potato soup.md").read_text(), "- my own\n")
        self.assertIsNotNone(self.draft("Potato soup")["new"])

    def test_a_meal_goes_to_the_page_meals(self):
        def do(command, text, **more):
            return tool.table(argparse.Namespace(**{"command": command, "source": text, "day": "", "meal": "", "amount": "", "left": False, "stars": 0, "note": None} | more))["meals"]

        (self.base / "graph/pages/Tea.md").write_text("type:: recipe\n\n- ## Steps\n\t- Boil it.\n")
        one, = do("plan", "Tea", day="2027-01-04", meal="dinner")
        self.assertEqual(tool.shelf_of(None)["meals"], [one])
        self.assertEqual(one["page"], "Tea")
        one, = do("rate", one["key"], stars=4)
        self.assertEqual((self.base / "graph/pages/Meals.md").read_text(), "- DONE Cook [[Tea]] for dinner ★★★★\n  SCHEDULED: <2027-01-04 Mon>\n")
        self.assertEqual((one["done"], one["stars"]), (True, 4))
        # Logseq may have written the name its own way.
        (self.base / "graph/pages/Meals.md").rename(self.base / "graph/pages/meals.md")
        self.assertEqual(len(do("plan", "Tea", day="2027-01-05", meal="lunch")), 2)
        self.assertFalse((self.base / "graph/pages/Meals.md").exists())

    def test_the_same_link_is_asked_for_once(self):
        self.add()
        self.assertEqual((self.add()["created"], self.asked.call_count), (False, 1))
        (self.base / "graph/pages/Mine.md").write_text(f"type:: recipe\nsource:: {self.file}\n\n- x\n")
        self.assertEqual((self.add()["page"], self.asked.call_count), ("Mine", 1))

    def test_pasted_text_has_no_source(self):
        (self.base / "graph/pages/Mine.md").write_text("type:: recipe\n\n- x\n")
        self.assertEqual(self.add(STORY)["page"], "Potato soup")
        self.assertNotIn("source::", self.draft("Potato soup")["new"]["top"])
        self.assertEqual(self.add(STORY)["page"], "Potato soup, pasted")
        with self.assertRaisesRegex(source.RecipeError, "There is a page Potato soup, pasted already"):
            self.add(STORY)

    def talk(self, command, talk):
        return tool.talk_of(argparse.Namespace(command=command, source=talk, provider="claude", model=""))

    def test_a_recipe_is_told(self):
        talk = {"id": "1700000000000", "title": "", "turns": [{"question": "Which dish?", "answer": "potato soup, 2 onions, some milk"}], "have": [], "enough": False}
        question = {"title": "Potato soup", "have": [{"amount": "2", "name": "onions"}, {"amount": "?", "name": "milk"}], "question": "How much\nmilk?", "enough": False}
        self.asked.side_effect = [question]
        talk = self.talk("ask", json.dumps(talk))["talk"]
        self.assertEqual((talk["title"], talk["turns"][1], len(talk["have"])), ("Potato soup", {"question": "How much milk?", "answer": ""}, 2))
        self.assertIn("2 onions, some milk", self.asked.call_args.args[0])
        self.assertEqual(tool.shelf_of(None)["talk"], talk)

        # No AI: what you said is there all the same.
        talk["turns"][1]["answer"] = "I never measure"
        self.asked.side_effect = tool.BookError("no answer")
        with self.assertRaisesRegex(tool.BookError, "no answer"):
            self.talk("ask", json.dumps(talk))
        self.assertEqual(tool.shelf_of(None)["talk"]["turns"][1]["answer"], "I never measure")

        told = ANSWER | {"original_title": "", "serves": "", "total": "", "hands_on": "", "author": "grandma Ann",
                         "ingredients": [{"amount": "2", "name": "onions", "note": "", "line": "2 onions"}, {"amount": "300 g", "name": "potatoes", "note": "", "line": "potato soup"}]}
        self.asked.side_effect = [told]
        made = self.talk("tell", json.dumps(talk))
        self.assertTrue(made["created"])
        self.assertEqual(made["notes"], ["No step says what to do with: onions.", "You named it, but it is not in this list: milk.", "These numbers are not in your answers, so they are converted or wrong: 300, 20."])
        top = self.draft(made["page"])["new"]["top"]
        self.assertIn("author:: grandma Ann", top)
        self.assertNotIn("source::", top)
        self.assertNotIn("\ntime::", top)
        self.assertIn("cook from memory", self.asked.call_args.args[0])
        self.assertNotIn("from a web page", self.asked.call_args.args[0])
        self.assertIsNone(tool.shelf_of(None)["talk"])
        self.assertEqual(json.loads((self.base / "data/recipes/talk-1700000000000.json").read_text())["done"], made["page"])

    def test_talks_wait_for_each_other(self):
        def words(number, answer):
            return json.dumps({"id": number, "title": "", "turns": [{"question": "?", "answer": answer}], "have": [], "enough": False})

        self.assertEqual(self.talk("hold", words("9", "soup")), {})
        self.talk("hold", words("10", "cake"))
        self.talk("hold", words("11", " "))
        self.assertEqual(tool.shelf_of(None)["talk"]["id"], "10")
        self.assertEqual(self.talk("forget", words("10", "cake"))["talk"]["id"], "9")
        self.assertEqual(len(list((self.base / "data/recipes").iterdir())), 3)
        with self.assertRaisesRegex((tool.BookError, source.RecipeError), "no number"):
            self.talk("hold", words("../x", "soup"))
        # Nothing to cook: the talk waits on.
        self.asked.side_effect = [ANSWER | {"is_recipe": False, "author": ""}]
        with self.assertRaisesRegex((tool.BookError, source.RecipeError), "not enough for a recipe yet"):
            self.talk("tell", words("9", "soup"))
        self.assertEqual(tool.shelf_of(None)["talk"]["id"], "9")

    def test_another_recipe_with_the_same_name(self):
        (self.base / "graph/pages/potato soup.md").write_text("- my own\n")
        self.assertEqual(self.add()["page"], "Potato soup, Ann")
        self.assertEqual((self.base / "graph/pages/potato soup.md").read_text(), "- my own\n")

    def test_only_the_recipe_and_its_tags_go_to_the_ai(self):
        (self.base / "graph/pages/Diary.md").write_text("- private #Secret\n")
        (self.base / "graph/pages/Tea.md").write_text("type:: recipe\n\n- ## My notes\n\t- private\n- ## About\n  tags:: #Recipes #Quick\n")
        self.add()
        prompt = self.asked.call_args.args[0]
        self.assertIn("Use one of these when it fits: Quick.", prompt)
        self.assertNotIn("rivate", prompt)
        self.assertNotIn("Secret", prompt)

    def test_a_page_without_a_recipe_makes_nothing(self):
        self.asked.side_effect = lambda *_args, **_more: {**copy.deepcopy(ANSWER), "is_recipe": False}
        with self.assertRaisesRegex(source.RecipeError, "does not look like one recipe"):
            self.add()
        self.assertEqual(tool.platen().all_notes(), [])

    def test_a_bad_diagram_is_asked_for_again_and_then_replaced(self):
        answers = [{**copy.deepcopy(ANSWER), "diagram": "nothing"}, {"diagram": "still nothing"}]
        self.asked.side_effect = lambda *_args, **_more: answers.pop(0)
        self.assertIn("The diagram is only the steps in a row: the AI did not manage a better one.", self.add()["notes"])
        self.assertIn("\t  [Peel.] -> [Cook] -> [Salt] -> (Serve)\n", self.draft("Potato soup")["text"])

    def test_what_is_missing_is_told(self):
        recipe = copy.deepcopy(ANSWER)
        recipe["ingredients"] = [{"amount": "?", "name": "potatoes", "note": "", "line": "500 g ziemniaków"}]
        notes = ai.check(recipe, {"text": STORY, "facts": {"ingredients": ["500 g ziemniaków", "2 cebule", "sól"]}})
        self.assertEqual(notes, ["On the page, but not in this list: 2 cebule; sól.", "The page gives no amount for: potatoes."])


class Shopping(unittest.TestCase):
    DAY = "2027-01-02"
    PAGE = ("- my own words\n- Shopping for 19 to 25 December\n  from:: 2026-12-19\n\t- Bread\n\t\t- DONE 1 baguette\n- and more\n")
    GROUPS = [["Vegetables and fruit", [["1 kg beetroot", False], ["2 onions", False]]], ["Dairy and eggs", [["250 g butter", False]]]]
    shop = tool.shopping

    def made(self, text=""):
        return self.shop.write(text, self.DAY, "2 to 8 January 2027", self.GROUPS)

    def test_a_list_is_written_and_read(self):
        text = self.made()
        self.assertEqual(text, "- Shopping for 2 to 8 January 2027\n  from:: 2027-01-02\n\t- Vegetables and fruit\n\t\t- TODO 1 kg beetroot\n\t\t- TODO 2 onions\n"
                               "\t- Dairy and eggs\n\t\t- TODO 250 g butter\n")
        found = self.shop.read(text)
        self.assertEqual(found["home"], self.shop.HOME)
        self.assertEqual(found["lists"][self.DAY][1], {"text": "2 onions", "done": False, "own": False, "count": 2, "unit": "", "said": "2", "name": "onions"})
        self.assertEqual(self.shop.read(""), {"home": self.shop.HOME, "lists": {}})
        with self.assertRaisesRegex(source.RecipeError, "is not a day"):
            self.shop.write("", "soon", "", [])

    def test_the_rest_of_the_page_stays(self):
        text = self.made(self.PAGE)
        self.assertEqual(text, self.PAGE.replace("- Shopping for 19", self.made() + "- Shopping for 19"))
        # Again, and nothing comes twice.
        self.assertEqual(self.made(text), text)
        self.assertEqual(sorted(self.shop.read(text)["lists"]), ["2026-12-19", self.DAY])

    def test_ticks_and_own_things_survive_a_new_list(self):
        text = self.shop.tick(self.made(self.PAGE), self.DAY, "2 onions", True)
        text = self.shop.add(text, self.DAY, "  coffee,\n the good one ")
        text = self.shop.add(text, self.DAY, "milk").replace("\t\t- TODO milk\n", "\t\t- DONE milk\n\t\t  two of them\n")
        new = self.shop.write(text, self.DAY, "2 to 8 January 2027", [["Vegetables and fruit", [["2 onions", False], ["3 kg beetroot", False], ["1 carrot", True]]]])
        self.assertIn("\t- Vegetables and fruit\n\t\t- DONE 2 onions\n\t\t- TODO 3 kg beetroot\n\t\t- DONE 1 carrot\n\t- Also\n\t\t- TODO coffee, the good one\n\t\t- DONE milk\n\t\t  two of them\n- Shopping for 19", new)
        self.assertTrue(new.startswith("- my own words\n") and new.endswith("- and more\n"))
        self.assertEqual([one["text"] for one in self.shop.read(new)["lists"][self.DAY] if one["own"]], ["coffee, the good one", "milk"])
        self.assertEqual(self.shop.tick(text, self.DAY, "2 onions", False).count("DONE 2 onions"), 0)
        # What a recipe needs is not thrown away, and your own goes with what hangs below it.
        self.assertIn("coffee, the good one\n- Shopping for 19", self.shop.drop(new, self.DAY, "milk"))
        for what, wanted in ((lambda: self.shop.drop(new, self.DAY, "2 onions"), "needed for a recipe"), (lambda: self.shop.tick(new, self.DAY, "1 kg beetroot", True), "changed meanwhile"),
                             (lambda: self.shop.add(new, self.DAY, "Milk"), "on the list already"), (lambda: self.shop.add(self.PAGE, self.DAY, "tea"), "no list for that week"),
                             (lambda: self.shop.add(new, self.DAY, " "), "nothing to put")):
            with self.assertRaisesRegex(source.RecipeError, wanted):
                what()

    def test_a_list_changed_in_logseq(self):
        # Spaces, another order, a note and a clock.
        text = ("type:: x\n\n- Shopping\n  from:: 2027-01-02\n  - also\n    - NOW tea\n      :LOGBOOK:\n      :END:\n  - Bread\n    - DONE 2 rolls\n")
        self.assertEqual([(one["text"], one["done"], one["own"]) for one in self.shop.read(text)["lists"][self.DAY]], [("tea", False, True), ("2 rolls", True, False)])
        new = self.shop.add(text, self.DAY, "salt")
        self.assertIn("      :END:\n\t\t- TODO salt\n  - Bread", new)
        self.assertTrue(self.shop.write(text, self.DAY, "x", [["Bread", [["2 rolls", False]]]]).startswith("type:: x\n\n- Shopping for x\n  from:: 2027-01-02\n\t- Bread\n\t\t- DONE 2 rolls\n  - also\n    - NOW tea\n"))

    def test_what_is_always_at_home(self):
        text = self.shop.home(self.PAGE, "honey, runny", True)
        self.assertTrue(text.startswith("- At home: salt, pepper, ") and text.split("\n")[0].endswith("baking soda, honey runny"))
        text = self.shop.home(text, "Salt", False)
        self.assertEqual(self.shop.read(text)["home"][0], "pepper")
        self.assertEqual(text.split("\n", 1)[1], self.PAGE)
        self.assertEqual(self.shop.read("- At home:\n")["home"], [])
        self.assertEqual(self.shop.home("type:: x\n\n- a\n", "tea", True).split("\n")[2][:15], "- At home: salt")

    def test_the_sheet_of_paper(self):
        paper = tool.shopping_paper
        sheet = {"title": "2 to 8 January", "dishes": "Beef goulash", "home": ["salt, 1 tsp"],
                 "groups": [["Vegetables and fruit", [{"said": "1½", "name": "żółte papryki"}] * 30], ["Bread", [{"said": "", "name": "a very long name " * 8}] * 20]]}
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "x.pdf"
            try:
                pages = paper.pdf(sheet, path)
            except source.RecipeError as problem:
                self.skipTest(str(problem))
            self.assertEqual(pages, 2)
            self.assertTrue(path.read_bytes().startswith(b"%PDF"))
            self.assertEqual(paper.pdf({**sheet, "groups": sheet["groups"][:1]}, path), 1)

    def test_printing(self):
        sheet = json.dumps({"title": "x", "dishes": "", "home": [], "groups": []})
        said = {"lpstat": "FollowMe\nAt_home\n"}

        def run(command, **_more):
            self.ran.append(command)
            return argparse.Namespace(returncode=self.fails, stdout=said.get(command[0], ""), stderr="no paper")

        self.ran, self.fails = [], 0
        with mock.patch.object(tool.shopping_paper.subprocess, "run", run), mock.patch.object(tool.shopping_paper.shutil, "which", lambda name: name), \
                mock.patch.object(tool.shopping_paper, "pdf", lambda _sheet, path: path.write_bytes(b"") or 2):
            self.assertEqual(tool.paper(argparse.Namespace(source="", printer="")), {"printers": ["FollowMe", "At_home"]})
            self.assertEqual(tool.paper(argparse.Namespace(source=sheet, printer="At_home")), {"said": "2 pages are on the way to At_home."})
            self.assertEqual(self.ran[-1][:3], ["lp", "-d", "At_home"])
            with self.assertRaisesRegex(source.RecipeError, "no printer Gone"):
                tool.paper(argparse.Namespace(source=sheet, printer="Gone"))
            self.assertNotEqual(self.ran[-1][0], "lp")
            self.fails = 1
            with self.assertRaisesRegex(source.RecipeError, "At_home did not take the list: no paper"):
                tool.paper(argparse.Namespace(source=sheet, printer="At_home"))

    def test_the_code(self):
        self.assertEqual(tool.shopping_paper.code(" "), "")
        self.assertEqual(tool.shopping_paper.code("x" * 1401), "")
        if tool.shopping_paper.shutil.which("qrencode"):
            self.assertTrue(tool.shopping_paper.code("- 1½ kg żurek").startswith("<svg"))


if __name__ == "__main__":
    unittest.main()
