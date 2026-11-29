# Decision log

Last updated: 2026-11-29 (Milestone 7: all five games, Ask Yukti Why? page, Journal)

## Confirmed
| Decision | Notes |
|---|---|
| Name, tagline, supporting line | From the master prompt |
| Audience ages 4–6 | Content model keeps room for 3–8 |
| Android first, landscape, phone + tablet | `orientation=4` (sensor landscape) |
| English only for MVP | Text lives in JSON so languages can be added later |
| MVP: 5 activities on 4 mechanics, 15–20 WHY entries | Built: sequence ×2 (Wash Your Hands, Brush Your Teeth), classify (Sort the Waste), choice (Eat Your Vegetables), drag-drop (Clean Your Room). 26 questions. Voice was added after phase 1 (text-to-speech, see below) |
| Health content reviewed by the project owner | Workflow built so others can join later |
| Godot 4.7.2, GDScript, GL Compatibility renderer, 2D | |
| No accounts, analytics, ads, chat or network in the child experience | |
| Licence: All rights reserved; private repository for now | Revisit if parts are open-sourced later |
| Character art: original flat-vector Yukti drawn in code from the concept board (Option 2) | Board is reference only. Final illustrated art can replace it later via the same API |
| Font: Fredoka (OFL), English only | Other languages deferred |
| Content ages 4-6 only: one child-facing answer per question | Other age bands added later as extra answers; draft age 4/5/6 wordings kept unused |
| Launch regions: UK first, India also planned | Content is tagged by region (`applies_to`); India needs its own sources, reviewers and question variants (docs/content/KNOWLEDGE_BASE.md) |
| External links only behind a grown-ups press-and-hold, only to registered https sources (the "i" button) | Required for a children's app; the app itself stays offline |
| Stars reward finishing, curiosity (asking Why) and trying it for real | Never speed or perfection |
| Choices are read aloud too: hover (mouse) or first tap (touch) hears "Is it ...?", a second tap chooses; one tap when Read aloud is off | `ListenGate`; there is no hover on a touchscreen, so touch needs the two-step |
| Audio narration is required: Yukti reads her words aloud by default (most 4-6 year olds cannot read yet); text-to-speech first, recorded voice decided later; a grown-up switch turns it off for readers | `Narrator` plays a recording if one exists for the unchanged text, else the device voice; see docs/audio/RECORDING.md |
| UK Health Knowledge Base v1.0 DRAFT imported to JSON (20 questions), plus 6 hand-written questions for the waste and tidying games; 19 sources; all draft | Importer: `tools/import_kb.gd`. Approval needs every required specialist role and is voided by later edits |
| Every game ends the same way: stars, then Ask Yukti Why? (if it has questions), Play again, All done | One shared `EndPanel` |
| Wrong answers are never punished: a kind word, and after two tries the right choice glows | Same rule in all five games |
| Hover reading is passive: it never cuts Yukti off, it waits and reads the choice the pointer is on | `Narrator.speak_hover` |
| The Back button is not read aloud (its arrow is enough); other buttons are | Child feedback |
| Games where the child chooses the order (Clean Your Room) never lock while Yukti is talking; her new line replaces the old one | A lock made a quick drop slide back |
| My Journal is a picture sticker book (a card and three stars per game) with a four-stage path (Starter, Explorer, Helper, Superstar: 0, 5, 10, 15 stars) instead of a row of stars | `StageBar`; no numbers, nothing leaves the device |
| Questions with no knowledge-base source may be hand-written, flagged `origin: hand_written`, never approved without a named reviewer; the importer keeps them | Used for the waste and tidying questions |

## Risks (open)
| Risk | Notes |
|---|---|
| Character design derives from AI-generated concept art | Rights and brand ownership unclear. Record the tool and its terms; consider commissioning an illustrator to finalise the design; get legal advice before registering or licensing the character |

## Proposed (in place, open to change)
| Decision | Why |
|---|---|
| Review record embedded in each content item | Simplest for the MVP; split to a separate file when there are >50 items or several reviewers |
| Drafts visible only in debug builds | Lets you develop without ever shipping unreviewed text |
| UI built in script, tiny scenes | Placeholder screens will be replaced by real art; revisit when visual style is chosen |
| Palette in `UiKit` from the board (brand purple buttons) | Documented in `docs/design/STYLE_GUIDE.md` |
| Procedural character with pose + expression names as the stable API | Cheaper than a rig; no walk/run cycles in the MVP |
| One home scene with 5 tappable objects; all art drawn in code | Placeholder environment art |

## Pending
- Who the specialist reviewers are (paediatric/public health, dietitian, dental, sleep, infection prevention, immunisation) and whether one person may fill several roles.
- India: sources, reviewers, question variants, and an in-app region setting (not before content exists).
- Reviewers for the new roles: `recycling_check` (Sort the Waste; its source, Recycle Now, refused automated access and has not been read), `early_years_check` (Clean Your Room and its questions) and a dietitian for Eat Your Vegetables (colour-vision and food choices).
- Whether the Journal's stage thresholds (0, 5, 10, 15 stars) and names suit children, and whether the smaller secondary buttons (72 to 96 px high) are big enough for small fingers on a phone.
- Touch behaviour (tap again, drag and drop) has only been tested with a mouse; test on a real Android device.
- India versions of the games: only Clean Your Room has no region tag; the others are UK-only until India sources exist.
- Dental review of the Brush Your Teeth order and wording (the NHS gives no step order; see docs/content/KNOWLEDGE_BASE.md).
- Specialist review of the handwashing steps and wording (steps are paraphrased from the NHS page; consider whether 10 steps is too many for age 4 and test with children).
- Who records the final voice (human recording vs keeping text-to-speech), UK accent now, Indian English with the India content; and checking text-to-speech on the target Android phones.
- Final illustrated character design and its rights (see Risks); the current vector Yukti is the working version.
- Android test device(s) and export setup (needs JDK + Android SDK).
- A "grown-ups" gate on the Parent area (currently a plain button).
- Notch / safe-area handling on phones.
- Monetisation (deferred).

## Rejected for MVP
3D, open world, multiplayer, voice recognition, generative AI chat, backend/accounts, leaderboards, streaks.

## Ask Yukti Why? is a separate, unlockable page
- **Decision:** Ask Yukti Why? is reached from Home (not embedded at the end of a task), is locked until a game with questions is finished, and shows only the questions of finished games. A chosen question shows its answer on its own page with the list hidden.
- **Why:** it keeps curiosity separate from the task, ties questions to what the child has just done, and removes the "other questions read while an answer plays" problem by construction instead of by a timed hover lock.
- **Consequence:** the end-of-game panel only offers Ask Yukti Why?, Play again and All done. Unlocking is derived from saved completion (`WhyUnlocks`), no extra save data.
