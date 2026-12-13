# QuestLog extraction — everything needed to build a tool on top

Sources inspected (2026-11-23 state):

- `chronos/docs/ai/QUESTLOG.md` — format & lifecycle rules (85 lines)
- `chronos/docs/ai/QUESTLOG.json` — current data (1 quest, `project-foundation`)
- `chronos/scripts/questlog-check.php` — dependency-free validator (176 lines, exit 0/1)
- `chronos/docs/ai/CURRENT.md` — the synchronized human checkpoint
- `chronos/AGENTS.md` — project rules referencing the QuestLog
- EOS origin: `eos/docs/ai/QUESTLOG.md|json` (59 quests, 336+ done steps),
  `eos/scripts/questlog-check.php` (delegates to shared parser),
  `eos/dev/backend/src/Modules/QuestLog/{QuestLog,QuestLogController,QuestLogModule}.php`
  and `eos/dev/backend/tests/Unit/Modules/QuestLog/*` (parser + controller unit tests)

## 1. What it is

`docs/ai/QUESTLOG.json` is a concise, machine-readable work log kept next to
`docs/ai/CURRENT.md`. Two files, same state, different detail: CURRENT.md is the
authoritative resume checkpoint; QUESTLOG.json is the short quest/step/Now/Next
view. They must never drift — every CURRENT.md update must update
QUESTLOG.json in the same change. Agents maintain it; the human (Adam) does not.

Chronos deliberately has NO visual consumer (unlike EOS, which has a
development-only Dashboard card via `GET /api/quest-log`). Chronos ships only
the data + validation contract. `QUESTLOG.json` must never enter production
release archives.

## 2. File locations

| Piece | Chronos | EOS |
| --- | --- | --- |
| Data | `docs/ai/QUESTLOG.json` | `docs/ai/QUESTLOG.json` |
| Rules doc | `docs/ai/QUESTLOG.md` | `docs/ai/QUESTLOG.md` |
| Checkpoint | `docs/ai/CURRENT.md` | `docs/ai/CURRENT.md` |
| Validator | `scripts/questlog-check.php` (standalone, no Composer) | `scripts/questlog-check.php` → `Unilu\Eos\Modules\QuestLog\QuestLog::parse()` (shared with Dashboard route; `composer questlog:check`) |
| Parser class | none (inline functions) | `dev/backend/src/Modules/QuestLog/QuestLog.php` (197 lines, phpstan types) |
| Consumer | none | Dashboard cards, dev-only: `QuestLogModule.php`, `QuestLogController.php` returns `{log, problem, git}`, frontend `modules/dashboard/quest-log.ts` |
| Tests | none yet | `dev/backend/tests/Unit/Modules/QuestLog/QuestLogTest.php`, `QuestLogControllerTest.php` |

## 3. Schema (see also questlog.schema.json in this scratchpad)

Top level — object, exactly these keys (no extras allowed):

- `version`: integer `1` (must be int, not `1.0`)
- `updatedAt`: UTC timestamp string, see §5
- `updatedBy`: one of `claude | codex | mimo | adam`
- `quests`: list of quest objects

Quest — required: `id, title, status, actor, updatedAt, steps`; optional: `doc, note`.
Step — required: `title, summary, status`; optional: `actor, commit`.

| Field | Rule (enforced by validator) |
| --- | --- |
| `actor`, `updatedBy` | enum `claude, codex, mimo, adam` |
| quest `status` | enum `active, paused, done` |
| step `status` | enum `todo, active, blocked, done` |
| `id` | 1–40 chars, `^[a-z0-9]+(-[a-z0-9]+)*$` (lower-case kebab-case), unique across all quests |
| `title` | one non-empty line, ≤ 80 chars (mb_strlen) |
| `summary`, `note`, `doc` | one non-empty line, ≤ 160 chars |
| `doc` | repo-relative path: not starting with `/`, no `..` |
| `commit` | `^[0-9a-f]{7,40}$` (lower-case short-or-full hash) |
| `updatedAt` | see §5 |
| all text | string, `trim() !== ''`, no `\n`, length limit |

Cross-field invariants:

- at most ONE step with status `active` per quest
- if quest `status` is `done`, ALL its steps must be `done`
- quest `id`s unique file-wide
- JSON decoded with depth limit 16; objects must not be lists and vice versa;
  unknown fields are rejected (`additionalProperties: false` semantics)

## 4. Lifecycle / derived semantics (for a tool's "view model")

- **Now** (per active quest) = its `active` step, or its `blocked` step when work
  cannot proceed.
- **Next** = first `todo` step after Now. If no active/blocked step exists, the
  first `todo` is Next and CURRENT.md must explain why nothing is active.
- **Main quest** = the most recently updated (`updatedAt`) `active` quest.
  Other `active` quests = side quests. `paused`/`done` quests stay visible in
  their states.
- A `blocked` step = current work waiting on a decision or external prerequisite.
- A `done` quest contains only `done` steps. Keep done quests until the file gets
  hard to scan; archive/remove deliberately, never incidentally.
- `commit` on a step = the last commit for that completed step.

## 5. Timestamp rule

`^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$` AND must round-trip through
`gmdate('Y-m-d\TH:i:s\Z', strtotime($v)) === $v` (rejects e.g. month 13) AND
`strtotime($v) <= time() + 300` (max 5 min clock-drift allowance; a local time
written with `Z` lands in the future and fails).

## 6. Agent rules (the "process contract")

1. Every `CURRENT.md` update ⇒ update `QUESTLOG.json` in the same change
   (start/complete step, decision, commit, pause, blocker, handover).
2. At start of work and at every update, diff `git status` against CURRENT.md +
   quests; uncommitted changes explained by neither become a quest with
   `actor: "adam"` (unless ownership known). Files CURRENT.md documents as
   intentionally untracked/generated are not quests.
3. Set top-level `updatedAt` + `updatedBy`, and `updatedAt` on every changed
   quest. UTC to the second.
4. Keep entries short and operational; evidence/decisions/risks live in their
   authoritative docs and CURRENT.md.
5. Run `php scripts/questlog-check.php` after EVERY edit (Chronos);
   `composer questlog:check` once Composer exists; part of the check gate.
6. Never record credentials, tokens, personal data, production records, private
   URLs, or secrets.

## 7. Validator contract (scripts/questlog-check.php)

- Reads `docs/ai/QUESTLOG.json` relative to project root (`dirname(__DIR__)`).
- Unreadable file → STDERR `docs/ai/QUESTLOG.json could not be read.` exit 1.
- Invalid JSON → STDERR `...: invalid JSON: <msg>` exit 1.
- Any rule violation → STDERR `docs/ai/QUESTLOG.json: <json-path> <message>`
  exit 1, e.g. `$.quests[0].steps[2].status must be one of: todo, active, blocked, done.`
  Error paths use JSONPath-ish notation: `$.quests[0].id`, `$.quests[0].steps[2].commit`.
- Success → STDOUT `QuestLog is valid (N quest(s)).` exit 0.
- First error wins (fail-fast). Validation order: root object → version →
  updatedAt → updatedBy → quests list → per quest (id format, id uniqueness,
  title, status, actor, updatedAt, doc, note, steps list) → per step (title,
  summary, status, done-consistency, actor, commit) → ≤1 active step.
- Proof limit (stated in the doc): passing proves only structural validity —
  not that claims match the worktree, commits, tests, or EOS state.

## 8. Design lessons from EOS (if your tool becomes a consumer)

- One parser shared by CLI check and HTTP consumer: a file the check accepts is
  a file the UI can render (EOS: `QuestLog::parse()` used by both).
- Errors name the JSON path of the offending value.
- Invalid file is surfaced as data (`{problem: ...}`), not a crash.
- Git data (branch, uncommitted files with short status, last 5 commits) is read
  live with fixed argv, no shell, `safe.directory` for the web user; on failure
  the git section is `null` and omitted.
- Consumer is development-only (`EOS_ENV=development`); route absent in prod.
- Frontend has a dedicated decoder module (runtime-validated, no `any`),
  step-state → progress-bar mapping, unit-tested.
- EOS scale reference: 59 quests (40 done / 12 active / 7 paused), 336 done
  steps — the format scales fine; pruning of old done quests is a deliberate act.

## 9. Tool-building suggestions

- Ship the JSON Schema (questlog.schema.json in the session scratchpad) for
  editor/CI validation; enforce the 3 cross-field invariants in code (unique
  ids, ≤1 active step, done-quest ⇒ all-done steps) since JSON Schema can't
  express them.
- Reuse the exact regexes/limits and the `$.quests[i].steps[j].field` error-path
  convention so tool output matches `questlog-check.php`.
- Compute the view model: main/side/paused/done grouping, Now/Next per quest,
  per-quest progress (done/total), blocked list, per-actor load, staleness
  (updatedAt age).
- If writing: always bump `updatedAt` (UTC, second precision, not future) on
  top level + touched quests; run the checker after every write; keep
  CURRENT.md and QUESTLOG.json in the same commit.
- Secrets/PII deny-list before persisting anything.
