# Content review workflow

Applies to every activity, question and line Yukti says. AI may draft; **people approve**. Unapproved content never ships.

## Where the record lives
Each item in `data/content/*.json` has a `sensitivity` (`general`, `health`, `safety`) and a `review` block. Knowledge-base questions use the full form:

```json
"review": {
  "status": "draft",
  "version": 1,
  "sources": ["SRC-001", "SRC-012"],
  "required_roles": ["paediatric_public_health", "jurisdiction_check", "infection_prevention"],
  "records": [
    {"role": "infection_prevention", "reviewer": "Name, role", "date": "2026-11-20",
     "decision": "approved", "notes": ""}
  ],
  "reviewed_hash": "",
  "next_review_date": "",
  "notes": ""
}
```
Simpler items (activities, dialogue) may use `reviewer` and `review_date` instead of `required_roles` and `records`.

## Statuses
| Status | Meaning |
|---|---|
| `draft` | Being written. Shown in debug builds only. |
| `in_review` | Ready for reviewers. |
| `needs_changes` | A reviewer asked for edits (say what in `notes`). |
| `approved` | Every required role signed off, and the wording has not changed since. The only status that ships. |
| `retired` | Withdrawn. Never shown. |

## Steps
1. **Draft** the question and answer; set `status: draft`. Note in `notes` if AI helped.
2. **Cite sources:** list the `SRC-` ids in `review.sources` (required for `health` and `safety`). Add any missing source to `sources.json`.
3. **Request review:** set `in_review`.
4. **Each required reviewer** works through the checklist below and adds a record to `review.records` with their `role`, name and role title in `reviewer`, the `date`, a `decision` (`approved` or `needs_changes`) and notes.
5. **Stamp it.** When every required role has approved, run
   `godot --headless --path . -s tools/review_report.gd -- --stamp <id>`
   then set `status: "approved"`. The stamp records exactly which wording was approved.
6. **Any later change** to the wording, answers, grown-ups note, regions or sources voids the approval ("content changed since it was reviewed"). Set the item back to `in_review`, raise `version`, and review again.
7. **Set `next_review_date`** (for health and safety items, at most 12 months). Before each release, `tools/review_report.gd` lists anything overdue.
8. **Before every release,** recheck each source URL and its displayed review date.

## Hand-written content
Some questions and activities (the waste and tidying games) were written without a knowledge-base source. They carry `origin: hand_written` (questions) and a `notes` field that says what they were based on and what the reviewer must check. They follow the same workflow: nothing is approved until the named reviewer signs off, and a `health` or `safety` item still needs sources.

## What the game enforces
An `approved` item is hidden from release builds if any of these is true: a required role has no complete approval; the item has no `reviewed_hash` or its wording changed since; a `health`/`safety` item has no sources; `version` is missing. Check everything with:

```
godot --headless --path . -s tools/review_report.gd
```
It also lists what each specialist role still has to review, and flags broken references and overdue reviews. Content is bundled in the app, so an installed app cannot notice that a date has passed: the date check is part of the release process, not something the game does on its own.

## Reviewer roles
`paediatric_public_health` (all health content), `jurisdiction_check` (which UK nations or other countries it applies to), `dietitian` (food), `dental` (teeth), `sleep` (sleep), `infection_prevention` (hand washing, germs, coughs), `immunisation` (vaccines), `recycling_check` (waste and recycling rules), `early_years_check` (everyday habits such as tidying). The role list per item is in `required_roles` and can be changed if your process differs; a person can fill several roles only if they are qualified for each.

## Reviewer checklist
- **Accurate:** matches the cited sources; simplified without becoming wrong.
- **Age fit (4-6):** short sentences, concrete words, one idea at a time, no figures in Yukti's voice (figures go in the grown-ups note).
- **Safe:** no diagnosis or treatment advice; nothing frightening or graphic; danger topics give direct instructions and point to a trusted adult.
- **Kind:** no shame (food, body, mistakes); no "because I said so"; foods are not "good" or "bad".
- **Honest:** uncertainty admitted where relevant; no claim that a habit prevents all illness.
- **Inclusive:** no assumptions about family, home, food, disability, sensory needs or local rules.
- **Right place:** the item's `applies_to` regions are correct and the grown-ups note says where guidance differs.
- **No secrecy:** never tells a child to keep something from a parent or trusted adult.

## Adding reviewers later
- Host the repository where changes can be reviewed (pull requests). Require that a content change is approved by someone other than its author.
- Each reviewer adds their own record; git history is the audit trail.
- Move `review` blocks to a separate file only if the data files become unwieldy.
