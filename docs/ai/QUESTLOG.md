# QuestLog

`QUESTLOG.json` is the short, machine-readable work log of Qreep: which quest (topic) is being worked on, its steps,
what happens now, what comes next, who does it, and the last commit of each finished step.

[CURRENT.md](CURRENT.md) is the detailed resume checkpoint. The two describe the same state at two levels and must not
drift. The format is the one EOS, WARD, SIGIL, RUNE, Chronos, COME and COMET use. Qreep is also the viewer: [modules/questlog/](../../modules/questlog/README.md) shows this file, and those of the other Places projects.

The **agents keep it**: Claude, Codex, and MiMo. Adam never has to edit it.

## Rules for agents

1. **Every `CURRENT.md` update updates `QUESTLOG.json` in the same change.** At the start of a new batch of requests,
   before each step, and after a finished step, a decision, a commit, a pause, or a blocking question.
2. **A new topic gets its own quest.**
3. **Record work nobody explained.** At the start of a session and at each update, compare `git status` with both
   files. Uncommitted changes that neither explains become a quest with actor `adam`, unless the owner is known. Close
   it once it is committed. Files that `CURRENT.md` says stay uncommitted on purpose are not work.
4. **Set `updatedAt` and `updatedBy`** at the top, and `updatedAt` on every quest you change. Take the time from
   `date -u +%Y-%m-%dT%H:%M:%SZ`, never from memory.
5. **Edit with exact replacements**, so the formatting (one step per line) stays. Never read and write the file in one
   expression: another agent may be working in the same tree.
6. **Run `scripts/questlog-check`** after every edit. It is part of `scripts/check`.
7. **Keep entries short.** Evidence and reasons belong in their own documents.
8. **Write nothing private.** These files are committed, and the repository goes to GitHub: no credentials, personal
   data, health data, places, work data, or private URLs.

## Format

```json
{
  "version": 1,
  "updatedAt": "2027-01-01T09:30:00Z",
  "updatedBy": "claude",
  "quests": [
    {
      "id": "status-tracking",
      "title": "Status files",
      "status": "active",
      "actor": "claude",
      "doc": "docs/ai/CURRENT.md",
      "note": "Optional one line, e.g. why it is paused.",
      "updatedAt": "2027-01-01T09:30:00Z",
      "steps": [
        {"title": "Add CURRENT.md", "summary": "Real state from the repository", "status": "done", "actor": "claude", "commit": "e8a4683"},
        {"title": "Add the checker", "summary": "scripts/questlog-check", "status": "active"},
        {"title": "Commit", "summary": "When Adam says so", "status": "todo"}
      ]
    }
  ]
}
```

| Field | Values |
| --- | --- |
| `actor`, `updatedBy` | `claude`, `codex`, `mimo`, `adam` |
| quest `status` | `active` (being worked on), `paused`, `done` |
| step `status` | `todo`, `active` (at most one per quest), `blocked` (waiting, e.g. on Adam), `done` |
| `id` | unique lower-case kebab-case, at most 40 characters |
| `title` | one line, at most 80 characters |
| `summary`, `note`, `doc` | one line, at most 160 characters; `note` and `doc` are optional |
| `doc` | path relative to the repository root; never absolute, never `..` |
| `commit` | optional lower-case Git hash, 7 to 40 characters: the step's last commit |
| `updatedAt` | UTC time to the second, not in the future |

A `done` quest has only `done` steps.

## Now and Next

**Now** is the quest's `active` step, or its `blocked` step when work cannot go on. **Next** is the first `todo` step
after it. The active quest updated last is the main quest; the other active ones are side quests.

## When the files get long

Move them to `history/` on purpose, not by accident: the old checkpoint as `history/CURRENT-<date>.md`, done quests as
`history/QUESTLOG-<date>.json`. Link them from `CURRENT.md`.

## What the check proves

That the file is well-formed, not that it is true. Whether its claims match the worktree, the commits and the tests is
for the agent to check.
