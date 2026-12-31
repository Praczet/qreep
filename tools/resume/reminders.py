#!/usr/bin/env python3
"""What is due, and which todos should you hear about now? Each day is told once.

Description: Reads kip's todos, remembers which ones were told, prints JSON: the new ones, all that
are due (for the bar), and those of the coming week.
Usage: reminders.py [--dry-run]

A date without a time counts from MORNING. If the machine was off, you hear it later,
up to LATE_DAYS after the day. What was told is kept in
~/.local/state/qreep/todo-reminders.json: ids and dates, never the text.
"""
import argparse
from datetime import datetime, time, timedelta
import json
import os
from pathlib import Path
import sys

from resume import for_today, read_json, read_todos

MORNING = time(8, 0)
LATE_DAYS = 7
STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "qreep/todo-reminders.json"


def moment(value):
    """"2027-01-04" or "2027-01-04T09:00" -> local time."""
    found = datetime.fromisoformat(value)
    return found if "T" in value else datetime.combine(found.date(), MORNING)


def examine(items, told, now):
    """-> todos to tell now, what is told afterwards, seconds until the next one (or None)."""
    fresh, kept, waits = [], {}, []
    for item in items:
        for kind in ("scheduled", "deadline"):
            value = item.get(kind)
            if not value:
                continue
            at = moment(value)
            key = f"{item['id']}|{kind}|{value}"
            if at > now:
                waits.append((at - now).total_seconds())
            elif now - at <= timedelta(days=LATE_DAYS):
                if key not in told:
                    fresh.append({"title": item["title"], "text": item["text"], "reference": item["source"]["reference"], "url": item["source"]["url"],
                                  "kind": kind, "time": value[11:], "days": (at.date() - now.date()).days})
                kept[key] = told.get(key) or now.isoformat(timespec="seconds")
    return fresh, kept, min(waits, default=None)


def save(told):
    STATE.parent.mkdir(parents=True, exist_ok=True)
    fresh = STATE.with_suffix(".new")
    fresh.write_text(json.dumps({"told": told}, indent=2) + "\n", encoding="utf-8")
    fresh.replace(STATE)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--dry-run", action="store_true", help="Print, but do not remember.")
    args = parser.parse_args()
    items, problem = read_todos()
    if problem:
        # Leave the memory alone: a graph that is away is not a graph without todos.
        print(problem, file=sys.stderr)
        return 1
    state = read_json(STATE)
    told = state.get("told", {}) if isinstance(state, dict) else {}
    fresh, kept, wait = examine(items, told, datetime.now())
    if kept != told and not args.dry_run:
        save(kept)
    now, coming, _ = for_today(items, datetime.now().date())
    print(json.dumps({"todos": fresh, "due": now, "coming": coming, "nextInSeconds": wait}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
