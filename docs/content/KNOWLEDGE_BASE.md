# Knowledge base: how the content is structured

Last updated 2026-11-29. The game reads only the JSON files in `data/content/`. The markdown draft in `docs/planning/` is the starting point they were imported from.

## Decisions
- **Ages 4-6 only.** One child-facing answer per question (`age_band: "4-6"`). The draft's separate age 4 / 5 / 6 wordings are kept untouched in `age_variants_draft` for later age bands; the game does not use them.
- **UK first, India planned.** Every question has `applies_to: ["GB"]` (including the hand-written ones). India content does not exist yet (see "Adding India").
- **Draft until specialists approve.** Nothing here is approved. Release builds show only approved items; debug builds show drafts.

## Files
| File | What it holds |
|---|---|
| `questions.json` | Questions and answers (schema v2, below): 20 from the knowledge base, 6 hand-written |
| `sources.json` | The source register: one record per source, with a stable id (`SRC-001`) |
| `regions.json` | The regions the game can serve (`GB`, `IN`) and their status |
| `activities.json` | The five games; `linked_questions` lists the questions each one shows; the fields each mechanic needs are listed below |
| `dialogue.json` | Yukti's own short lines (greetings, "Which bin does it go in?", Journal messages), each with a review block |

## A question (schema v2)
```
id                 Q-HYGIENE-001          stable; never reuse; do not rename
kb_ref             H1                     the number in the original draft
category, topic    personal_hygiene / handwashing
question_kind      why | how | when | what | other
question           canonical wording
alt_phrasings      []                     other ways a child might ask (for later)
applies_to         ["GB"]                 regions; omit to apply everywhere
sensitivity        health                 health | safety | general (health/safety need sources)
answers[]          one entry per age band:
    age_band         "4-6"
    short_answer     what Yukti says (child-facing; no numbers)
    real_life        the "try it for real" idea
    child_text_basis age5 (or age4_because_age5_has_numerals)
age_variants_draft {"4","5","6"}          original wordings, unused for now
grown_ups_note     safety, jurisdiction, source_dates   (for the grown-ups area; figures go here)
related            [question ids]         suggestions for the "what next" list
review             see docs/REVIEW_WORKFLOW.md
```
Optional: `variant_of` (the id of the question this is a regional variant of), `explanation`, `analogy`, `fun_fact`, `narration`, `media` on an answer.

## Rules the importer applied (mechanical, not medical)
- Child answer = the draft's **age 5** wording; if that contains numerals, the **age 4** wording instead (only Q-SLEEP-003 so far). Figures such as fluoride strength or hours of sleep stay out of Yukti's voice and belong in the grown-ups note.
- Text such as `--` and ` --- ` became proper dashes. No wording was otherwise changed.
- Each URL in an item was matched to the source register; unmatched URLs stop the import.
- Required reviewers per item come from the draft's checklist (e.g. dental for teeth, dietitian for food). Edit `required_roles` in the data if your process differs.
- `related` and `topic` are navigation only and were assigned by the importer; adjust freely.

## Known editorial follow-ups (for the reviewer)
- **Q-HYGIENE-003 (how to wash hands):** the age-5 wording leaves out rinsing and drying; those are in the age-4 and age-6 wordings. Decide the final child wording before approval. The Wash Your Hands steps will need an ordered list (wet, soap, palms, backs, between fingers, thumbs, fingertips, rinse, dry) approved by the reviewer.
- **Q-SLEEP-003 (how much sleep):** the numbers come from local NHS trust pages, not a national source; the child wording now says no figure.
- **Q-HYGIENE-004/005:** sources include "Bedsluton Children's Health"; check the organisation's name and URL.
- **NHS handwashing page:** its displayed review date (27 January 2026) has passed; recheck it.
- **Hand-written questions:** Q-WASTE-001 to 003 and Q-TIDY-001 to 003 were written for the Sort the Waste and Clean Your Room games from general knowledge, with no checked source (Recycle Now refused automated access). A recycling reviewer and an early-years reviewer must check them. The waste ones carry a "rules vary by council" note in the grown-ups text.
- **Vaccines (Q-GERMS-003):** have the immunisation reviewer check tone for children who find needles worrying.

## Importing and re-importing
```
godot --headless --path . -s tools/import_kb.gd -- --dry     # check only
godot --headless --path . -s tools/import_kb.gd              # write the JSON
```
Re-running is safe: a question whose wording is unchanged keeps its review record; if its wording changed, earlier approvals move to `review.history`, the version increases and it returns to draft. Once reviewers start editing the JSON directly, treat the JSON as the master and stop re-importing from the markdown (or keep editing the markdown and re-import only when no one else has touched the JSON).

## Hand-written questions
Questions that are not in the knowledge base (for example the Sort the Waste ones) carry `"origin": "hand_written"` and an empty `kb_ref`. The importer leaves them alone and keeps them on every re-import. Move them into the knowledge base when a reviewer has the source.

## Adding content
1. **New question in the same style:** add a section to the markdown (or add the object straight to `questions.json`), give it the next id in its category, list its sources, and set `status: draft`.
2. **New source:** append a record to `sources.json` with the next `SRC-nnn` id; set `status: unverified`, fill `licence_note` after checking reuse terms, and record the date you checked it.
3. **New activity link:** add the question ids to the activity's `linked_questions`.
4. Run `tools/review_report.gd`: it checks every source, related-question and activity id exists.

## Adding another age group
Add a second object to the question's `answers` list with the new `age_band` (for example `"7-8"`), reviewed like any other wording. `ContentStore.AGE_BAND` selects which band the game serves; `answer_for(question)` returns it. No other change is needed. Reuse `age_variants_draft` as a starting point.

## Adding India
1. **Sources first.** Add India-appropriate sources to `sources.json` with `regions: ["IN"]`. Candidate authorities to evaluate (not yet checked, and current documents must be confirmed): the Ministry of Health and Family Welfare, the Indian Academy of Pediatrics, ICMR-NIN's dietary guidance for Indians, FSSAI "Eat Right India", the Indian Dental Association, and the national immunisation schedule.
2. **One record per region.** Where India guidance differs (food groups, the immunisation schedule, "5 A Day", free dental care, units), write a separate question record with `applies_to: ["IN"]` and `variant_of` pointing at the UK one. Where the guidance is genuinely identical, add `"IN"` to `applies_to` only after an India reviewer has checked it against Indian sources.
3. **Reviewers.** The same specialist roles apply, but they must be qualified for India. Change `required_roles` or add a role such as `india_jurisdiction_check`.
4. **Switch it on.** Set the region's `status` to `active` in `regions.json`, then add an in-app way to choose the region (a grown-ups setting, not location detection). Until India content exists, `ContentStore.set_region("IN")` shows no questions, which is why there is no in-app switch yet.
5. **Language and culture.** English is fine for a start, but foods, names and examples in the stories should suit Indian families too, and Hindi or other languages need their own review.

## Step-by-step activities (sequence games)
An activity with `"mechanic": "sequence"` and a `steps` list plays as the "What comes next?" game (`scripts/activities/sequence_game.gd`). The steps are health content: they are covered by the activity's review record and approval fingerprint, so editing one voids its approval.

```
steps[]:   id, label (short, on the picture card), text (caption), say (Yukti's line),
           anim (picture to play; see HandsAnimation.STEP_IDS), nhs_step ([source step numbers])
ask_first, finish_line, try_it_line   Yukti's opening, closing and real-life lines
grown_ups_text                        shown behind the grown-ups gate (the "i" button)
review.sources                        the sources the "i" button lists and may open
linked_questions                      the questions offered under "Ask Yukti Why?"
```
Handwashing is the first. Its 10 steps cover all 11 NHS steps (the NHS "dry" and "turn off the tap with the towel" steps share one card). Brush Your Teeth is the second (below). To add another routine: add an activity with its own steps and sources, and a drawing class next to `HandsAnimation` and `TeethAnimation` (chosen by the activity's `animation` field).

## The other three games
Each is data-driven: the activity's `mechanic` picks the game, and its content is covered by the activity's review record and approval fingerprint (`bins`, `colours` and `items` are reviewed text, so editing one voids an approval).

| Mechanic | Game (class) | Fields |
|---|---|---|
| `classify` | Sort the Waste (`ClassifyGame`) | `bins`: id, label, ask ("Does it go in the recycling bin?"), color. `items`: id, label, bin, say. Pictures: `WastePictures` |
| `choice` | Eat Your Vegetables (`PlateGame`) | `colours`: id, label, hex, ask ("Can you find something green?"). `items`: id, label, colour, say. Two foods per colour; each round shows one food of the colour and two others. Pictures: `FoodPictures`. Every food is a fruit or vegetable, so no food is called good or bad |
| `drag_drop` | Clean Your Room (`TidyGame`) | `bins` (the places) and `items` as for Sort the Waste. Played by dragging, or by tapping the thing and then the place. Pictures: `RoomPictures` |

All three also use `ask_first`, `finish_line`, `try_it_line` (required: it gives the third star), `grown_ups_text`, `review` and `linked_questions` like the sequence games. Adding a thing means adding a picture id to the game's picture class; a test fails if an item has no picture or a bin that does not exist. A new game also needs `WhyUnlocks.is_playable` to know its mechanic.

## Ask Yukti Why? and unlocking
The Ask Yukti Why? page offers a game's questions only once that game is finished and playable (`WhyUnlocks`). A game with no `linked_questions` cannot unlock anything, and a test checks every playable game has questions and a try-it line so all three stars can be earned.

## External links (the "i" button)
The "i" opens a grown-ups sheet only after a 1.6-second press-and-hold. The sheet lists the activity's sources and can open each in the web browser. `ExternalLinks` refuses anything that is not an https address listed in `sources.json`. Children never reach it unaided; test the gate with a child before release.

## Stars (rewards for effort, not speed)
1 star for finishing, a 2nd for asking at least one Why question, a 3rd for taking the real-life challenge ("Try it for real!" on the Why page). No timers, no penalties, no streaks; wrong picks cost nothing. The Journal shows each game's stars and a four-stage path (0, 5, 10 and 15 stars of the 15 possible).

## Brush Your Teeth (second sequence game)
Seven steps in `activities.json`, using the teeth pictures (`animation: "teeth"`): toothpaste, inside, outside, chewing tops, gums, about two minutes, spit without rinsing. Each step has an `nhs_basis` quoting the NHS advice it rests on.

- **Source:** the NHS "Children's teeth" page (SRC-002) and "How to keep your teeth clean" (SRC-018, added with this game; both last reviewed 30 June 2025, next review due 30 June 2028).
- **No NHS step order:** the NHS gives advice, not numbered steps, so the game's order is a teaching sequence (surfaces in the order the NHS lists them, then gums, then time, then spit). A **dental reviewer must confirm the order** and say whether any order of surfaces should be accepted.
- **Pages disagree:** for ages 3-6 one page gives 1,000-1,500ppm fluoride toothpaste, the other 1,350-1,500ppm. This stays in the grown-ups text only; the dentist decides.
- **Not in Yukti's voice:** fluoride strength and minute counts as numerals (a test enforces no numerals in step wording).
- **To check:** whether 7 steps suits age 4; the "don't rinse" wording for children; the NHS "egg timer" suggestion (the game says "a timer can help").
- Sources added by hand (like SRC-018) survive a re-import of the markdown draft.
