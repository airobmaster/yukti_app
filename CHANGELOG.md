# Changelog

Format based on [Keep a Changelog](https://keepachangelog.com/). The project is pre-release.

## [Unreleased]

### Added (Milestone 2: look and feel)
- Yukti as an original flat-vector character drawn in code: 10 expressions, 7 poses, blinking, breathing, waving, hop on tap.
- `CharacterSlot` (fits her into any layout, reacts to taps) and `SpeechBubble`.
- Illustrated Home scene with five tappable objects, readable labels, and star badges for finished activities; works on any landscape shape.
- Title and Activity screens now show Yukti; brand purple buttons; Fredoka font (SIL OFL).
- Yukti's own lines live in `data/content/dialogue.json` and go through the review gate.
- Style guide (`docs/design/STYLE_GUIDE.md`), character concept board kept as reference, developer tools: character gallery, contact-sheet renderer.

### Changed (README shows the game and Yukti)
- The README opens with the Title screen (the game name, tagline and Yukti), has a "Meet Yukti" section with her character description, and a "Screens" gallery (Home, a game, Ask Yukti Why?, My Journal). Pictures are in `docs/design/screenshots/` and were taken from the game with developer-only items hidden.

### Changed (documentation brought up to date)
- README rewritten (status, a feature list covering all five games, Ask Yukti Why?, stars and Journal, narration, grown-ups, privacy). DECISIONS gains the decisions made since Milestone 2 and drops settled or stale items. KNOWLEDGE_BASE documents the fields of the classify, choice and drag-drop games, unlocking and hand-written questions. RECORDING lists the new id kinds and the Why page flow. REVIEW_WORKFLOW covers hand-written content. STYLE_GUIDE covers the picture outlines, button pictures and the smaller secondary buttons. CONTRIBUTING gains "Adding a game". PRIVACY and the in-app grown-ups text now agree about which settings are saved.

### Changed (Journal: progress to the next stage)
- The row of 15 stars at the top of the Journal is replaced by a path with four stage markers (Starter, Explorer, Helper, Superstar) that fills as stars are won; the three stars on each game card stay. A stage opens at 0, 5, 10 and 15 stars (an even split of the 15 possible; easy to change in `StageBar`). New `StageBar`; Journal checks updated.

### Fixed (Sort the Waste: the third star)
- The third star comes from "Try it for real!" on the Ask Yukti Why? page, which only appears when the game has a try-it line. Sort the Waste had none, so its third star could never be earned. Added "Sort your rubbish with a grown-up!" (part of the reviewed text). A new check makes sure every playable game has questions and a try-it line. Recording script 220 lines.

### Changed (My Journal as a sticker book)
- The Journal is now a picture sticker book instead of a text list: a card for each of the five games with its picture, its name and three stars (1 finished, 2 asked Yukti why, 3 tried it for real). Games not played yet are faded; tapping any card opens that game (hover or first tap says its name first), so the Journal doubles as "play again". A row of 15 stars at the top shows everything won so far, and Yukti greets the child with a line that follows progress (nothing yet / some stars / every star), praising effort. No numbers, no scores to compare, nothing leaves the device. New dialogue lines journal_empty, journal_some, journal_all. 5 new checks.

### Fixed (Clean Your Room: no waiting for Yukti)
- After a right drop the game stayed locked until Yukti had finished her explanation, so dragging the next thing to its place straight away was refused and the thing slid back. Nothing is locked now while she talks: the next drop or tap is accepted at once and her new line simply replaces the old one. Only the very end (all six away) closes the game. Two new checks.

### Added (Milestone 7: Clean Your Room)
- Fifth and last game: the first real drag and drop. Six things lie around Yukti's room (teddy, ball, story book, picture book, dirty sock, T-shirt) and the child puts each in its place: toy box, book shelf or wash basket. Two ways to play: DRAG a thing onto its place, or TAP the thing and then TAP the place (a first tap on a place says "Does it go in the toy box?", the second puts the thing there), so it works with a mouse, a touchscreen or a shaky hand. A wrong place is never punished: the thing slides back with a kind word, and after two tries the right place glows. The room empties as things are put away. Reduce motion gives a plain fade.
- New `TidyGame` and `RoomPictures`. The drag was also checked with real mouse events in a window (the sock followed the pointer and was put away), not only through test calls. Not yet tried on a touchscreen.
- Three hand-written questions (tidy toys, dirty clothes, books on the shelf) unlock Ask Yukti Why? when it is finished; topic picture "tidy". Draft content, no source, new reviewer role `early_years_check`. Dialogue lines tidy_ask and tidy_pick added. All five games are now playable. 26 questions in total.

### Added (Milestone 6: Eat Your Vegetables)
- Fourth complete game, "build a colourful plate". Yukti asks "Can you find something green?" (then red, orange, yellow, purple) and the child picks it from three fruit and vegetable cards; each right pick goes onto the plate (five colours, five foods). The colour is shown (a swatch), written and spoken, and every card also has the food's picture and name. Gentle rules as in the other games (kind word, glowing card after two tries). Hover or first tap says "Is it the broccoli?"; the next tap chooses.
- Ten foods drawn in code (broccoli, cucumber, tomato, strawberry, carrot, orange, banana, sweetcorn, aubergine, plum). Every food is a fruit or vegetable: nothing is called good or bad and the game makes no nutrition claims; the idea comes from the knowledge base's "make a colourful plate". New `PlateGame` and `FoodPictures`.
- Finishing it unlocks its three Ask Yukti Why? questions (variety, why fruit and vegetables, new foods) and the end panel offers the button. Content is a DRAFT for a dietitian, paediatric public health and jurisdiction reviewers (notes list what to check, including colour-vision). Test for "unplayable placeholder" now uses Clean Your Room.

### Changed (Back is silent)
- The Back button is no longer read aloud on hover: its arrow is enough. It still goes back with one tap. Recording script 159 lines.

### Added (Ask Yukti Why? for Sort the Waste)
- Three questions (Why do we sort our rubbish? / What happens to food waste? / Why should I put litter in a bin?) linked to Sort the Waste, so finishing it now unlocks Ask Yukti Why? for it and the end panel offers the button. New topic picture "recycling". Questions are drafts (no source read; `recycling_check` + `jurisdiction_check` reviewers) and flagged `origin: hand_written`: `tools/import_kb.gd` now keeps such questions on a re-import. 23 questions in total.

### Added (Milestone 5: Sort the Waste)
- Third complete game. Yukti shows one thing at a time (newspaper, banana peel, crisp packet, plastic bottle, apple core, used tissue, tin can: seven, in a different order each play) and the child picks Recycling, Food waste or Rubbish. Same gentle rules as the other games: a wrong bin is set aside with a kind word, after two tries the right bin glows, a right bin gets a one-line explanation and the thing shrinks into it. Hover or first tap on a bin makes Yukti ask "Does it go in the recycling bin?"; the next tap chooses. Reduce motion gives a plain fade.
- New `ClassifyGame` (data-driven from the activity's `bins` and `items`), `WastePictures` (vector pictures of the things and bins) and a shared `EndPanel` (stars, Ask Yukti Why? when the game has questions, Play again, All done) now used by every game.
- Content is a DRAFT: written from general knowledge of UK kerbside rules, not from a checked source (the Recycle Now site refused automated access). Added SRC-019 (unverified, "not yet read") and a new reviewer role `recycling_check`; UK only for now. `bins` and `items` are part of the reviewed text. No Ask Yukti Why? questions exist for waste yet, so the game earns one star. Recording script 151 lines.

### Changed (Why page: arrows, icons, placeholder fix)
- The answer page has Previous / All questions / Next buttons across the top (arrows go to the neighbouring question of the same game and read it in full; Previous is off on the first question, Next on the last). "More questions" became "All questions".
- The "?" picture on the Ask Yukti Why? buttons is now a speech bubble (the words already end in "?"). New glyphs: speech, list, next.
- Only real, playable games unlock questions. A placeholder (Eat Your Vegetables) that was "finished" with the temporary test button no longer appears. Recording script 131 lines.

### Changed (Ask Yukti Why? in three steps)
- Step 1 shows only the names of games the child has FINISHED (unfinished games, such as Eat Your Vegetables, are no longer shown, not even locked). Step 2 shows that game's questions, with an "All games" button back. Step 3 is the answer page. Arriving from the end of a game goes straight to step 2.
- Choosing a question always reads the WHOLE question again, then its answer, then the try-it idea (whatever was half-heard on hover is cut off). New line why_pick_task; why_chip_locked removed. Recording script 129 lines.

### Changed (Ask Yukti Why? is its own page)
- "Ask Yukti Why?" is now a separate place, opened from a button on Home (and from the end of a game). It shows a padlock until the child has finished a game that has questions; tapping it then makes Yukti say "Play a game first. Then you can ask me WHY!".
- It offers only the questions of finished games: finishing Wash Your Hands opens the handwashing questions, finishing Brush Your Teeth adds the teeth ones. Games still to finish appear as locked chips. New `WhyUnlocks` helper decides this.
- A chosen question opens its answer on its own page with the list of questions hidden, so no other question can be hovered or read while an answer plays (this replaces the earlier hover-lock). "More questions" stops Yukti and returns to the list. "Try it for real!" is on the answer page. Stars are unchanged (1 finish, 2 ask, 3 try it for real).
- The end of a game now shows stars with three buttons: Ask Yukti Why?, Play again, All done. The old embedded `WhyPanel` is removed. Dialogue: added why_locked, why_pick, why_chip_locked; removed sequence_why_intro. Dev note on Home shortened. Recording script now 128 lines. Smoke test passes (no failures).

### Superseded (Ask Yukti Why? stays quiet while an answer is read)
- Hovering the questions reads them, as before. Once a question is chosen, hovering the other questions is switched OFF (and nothing waiting is queued) until its answer has been read in full (question if not just heard, then answer, then the try-it idea); then hovering reads questions again. A safety timer (30 s) always switches it back on, and with Read aloud off it is never held up. The Try it for real, Play again and All done buttons follow the same switch. A deliberate tap is never blocked. 265 checks.

### Changed (hovering no longer cuts Yukti off)
- Hovering a choice is passive, so it no longer interrupts Yukti mid-sentence. If she is asking a question or explaining, the hover waits; when she has finished she reads the choice the pointer is on at that moment (the latest one, not one it passed over earlier), and nothing if the pointer has left the choices. Moving from one choice to another still cuts the first choice short. A deliberate tap or click is never held back. A hovered choice is not what Yukti repeats when tapped (she repeats her own last line). New `Narrator.speak_hover`; 254 checks.

### Added (teaching "tap again")
- A first touch on a choice now also shows a green "tick, Tap again" badge on that card (it pulses gently, not in Reduce motion) and, for the first 3 touches of a session, Yukti says "Tap again if it's this one!" after the question, so a child who cannot read learns that a second tap chooses. The card background is tinted yellow while its picture and badge keep their own colours. Tests now 244 checks.

### Added (hear the choices)
- Children who cannot read can now HEAR every choice, not only Yukti's own lines. Mouse: hovering a choice reads it aloud and clicking chooses. Touch: the first tap makes Yukti ask "Is it wet hands?" and highlights the card; a second tap on the same card chooses it (tapping another card moves the highlight; it relaxes after 6 s). With Read aloud off, or on a device with no voice, one tap chooses at once, so readers are not slowed down.
- Applies to the picture cards in both games, the Ask Yukti Why questions (a question just heard is not repeated before its answer), and the objects in the room (their names are read). Back, Play, My Journal, Try it for real, Play again and All done are read on hover; one tap still acts.
- The recording script now includes the choice lines ("Is it ...?"), the object names and the button labels. `ListenGate` is the one component that does this.
- Tests now 238 checks (touch, mouse, highlight, read aloud off, no voice, recording script).

### Added (Milestone 4: Brush Your Teeth)
- Brush Your Teeth is a complete game on the shared "what comes next?" mechanic: seven steps (toothpaste, inside, outside, chewing tops, gums, about two minutes, spit without rinsing) with nine hand-drawn pictures built around a smiling cartoon tooth shown from the side, so each picture shows which surface is being brushed.
- Content rests on two NHS pages (the existing "Children's teeth" and the new "How to keep your teeth clean", SRC-018). The NHS gives no numbered brushing steps, so the order is a teaching sequence that a dental reviewer must confirm; the two pages also disagree on fluoride strength for ages 3-6, which stays in the grown-ups text. See docs/content/KNOWLEDGE_BASE.md.
- Shared picture base `StepAnimation` (HandsAnimation and the new TeethAnimation build on it); the activity's `animation` field picks the pictures. The importer now keeps sources added by hand.
- Tests now 223 checks (brushing data, every picture, a full play-through, hands unchanged).

### Changed (voice: Heera)
- Yukti's voice is now Heera (a female Indian-English voice) whenever the device has it; otherwise the best female English voice. The grown-ups Voice button still lets a grown-up pick another voice on that device.

### Changed (child-friendly voice)
- The default voice is now a female English voice at a raised ("child-like") pitch instead of whichever voice came first (a male one on Windows). Preference: British, then American, then Indian English; female before male. No device has a real child voice.
- For grown-ups: "Voice" and "Pitch" buttons (each plays a sample) to choose the voice and pitch on each device; saved by voice name.
- Speech now uses the engine's own interrupt, and a line the engine cancels is spoken again once instead of being skipped (so a question is not lost and only its answer heard). Speech rate 0.9.

### Added (playable without reading)
- **Read aloud (on by default):** most children aged 4-6 cannot read yet, so Yukti speaks her lines (title welcome, home greeting, every prompt, step instruction, hint, question, answer and real-life idea). Uses the device text-to-speech voice (British English preferred) for now; recorded voices can be dropped in later with no code change (`docs/audio/RECORDING.md`). Grown-ups can switch Read aloud off in the For grown-ups area (saved on the device); text always stays on screen and the game works muted.
- Tap Yukti or her speech bubble (it shows a speaker picture) to hear a line again; she finishes a sentence before the next round.
- Picture buttons (play, back, book, replay, tick, star) and a picture for each Ask Yukti Why topic (hands, shower, plate, apple, glass, tooth, moon, ball, a friendly germ, a shield), so the buttons can be understood without reading.
- Shorter prompts for early readers (a test fails if a Yukti line passes 10 words or an activity prompt 8). New `tools/recording_script.gd` exports all 85 spoken lines (825 words) to `docs/audio/recording_script.csv`, and tracks recordings against the text they were made from.
- Privacy text updated: voice comes from the device or bundled recordings; the app never records or listens.

### Changed (title greeting, gentler)
- The Namaste-to-wave changes on the Title screen are now slow and smooth: arms take about a second to settle (`pose_speed`, calmer on this screen only), the wave eases in and out instead of cutting off, the folded-hands shape only appears once the hands actually meet, the bow is slower, and the face changes about 0.7 s after the arms. Namaste now holds for 4.2 s and the wave for 4 s.

### Changed (title greeting)
- On the Title screen Yukti now loops gently between Namaste (folded hands, small bow, about 3 s) and a wave (about 3.5 s). The loop waits while she giggles after a tap, and stays still (Namaste) in Reduce motion mode.
- Timers that drive pauses (the greeting loop, the tap reaction, the pauses in the game) are now Timer nodes, so pressing Back mid-pause cannot trigger a call on a freed screen.

### Added (replay)
- "Play again" on the end panel of every activity (and on placeholder activities once completed). It restarts the activity from the first question with the cards reshuffled; stars already earned are kept, and replaying earns nothing extra.

### Fixed
- A long "Ask Yukti Why?" explanation pushed the bottom of the page off the screen. The explanation now scrolls inside its card, and the whole game scrolls as a safety net on small screens. New regression tests (138 checks).

### Added (Milestone 3: Wash Your Hands)
- Wash Your Hands is a complete game: ten steps (covering all 11 NHS steps), a picture-card "what comes next?" mechanic with gentle hints and no penalties, ten hand-drawn vector animations plus ready and clean-hands scenes, Yukti reacting to each step, then "Ask Yukti Why?" with the linked questions, and a real-life challenge.
- Stars for effort: finish, ask a Why, try it for real.
- The "i" button: press-and-hold grown-ups gate, then a sheet with the sources and a button to open the NHS page in the browser (only registered https sources; `ExternalLinks`).
- Reusable `SequenceGame`, `HandsAnimation`, `WhyPanel`, `ProgressDots`, `InfoButton`, `SourceSheet`; steps are covered by the review fingerprint.
- `tools/animation_sheet.gd`; tests now 136 checks (game flow, hints, stars, gate, links).

### Added (knowledge base import)
- UK Health Knowledge Base v1.0 DRAFT converted to `data/content/questions.json` (20 questions, schema v2) and `sources.json` (17 sources); all draft. Importer: `tools/import_kb.gd` (idempotent, keeps review work).
- Regions: content tagged `applies_to` (GB now; IN planned); `ContentStore.region`, `answer_for`, `sources_for`.
- Review gate: multi-role sign-off, approval voided if wording changes (reviewed_hash), review dates, cross-reference checks; `tools/review_report.gd` lists what each reviewer role still owes and can `--stamp` an approval.
- Activities now link to the real questions (Wash Hands 5, Brush Teeth 3, Eat Vegetables 3). Clean Your Room and Sort the Waste have none yet.
- Docs: `docs/content/KNOWLEDGE_BASE.md`; rewritten `docs/REVIEW_WORKFLOW.md`. Tests now 107 checks.

### Changed (round 3)
- The Title screen (the Play page) greets with Namaste (folded hands, small bow). New `namaste` pose and mood. Home keeps the wave.
- Yukti is right-handed: waving, pointing and thinking use her right hand (the screen-left arm).
- Fixed the fingers of the screen-left hand: they converged instead of fanning out (wave, celebrate, cheering and shrug poses).

### Added (character life, round 2)
- Yukti's eyes follow the pointer (and a `gaze_target` the game can set, e.g. to look at the sink).
- Idle fidgets: look around, head tilt, foot tap.
- **Reduce motion** setting in the grown-ups area (saved locally); stops all character movement.
- Proper hands: relaxed, open, point and fist, with thumbs; the pointing finger is clearer.
- Moods: named pose + expression pairings (e.g. thinking = Think pose + Thinking face; done = Celebrate + Proud). Screens now use moods.
- Think pose fixed: the forearm and fist are now in front of the sleeve and rest under her chin.
- More tests (72 checks), including gaze, fidgets, moods and the saved setting.

### Changed (character polish)
- Fixed a dark rim of hair showing around Yukti's cheeks and chin (back hair is now a cap above the face).
- Ponytails curl at the tip and sway; added eyelid lines, neckline with chin shadow, and a hair shine.
- Finishing an activity now shows the *celebrate* pose with the *proud* expression.
- Removed the hover caption on Home objects (names stay on the labels; screen readers still get them).
- Character gallery scrolls so every expression and pose is reachable.

### Added (Milestone 1)
- Godot 4.7.2 project: landscape, GL Compatibility, 2D.
- Placeholder screens: Title, Home, Activity, Journal, For grown-ups, with Back navigation (including the Android Back button).
- JSON content loader and review gate: release builds show only approved content with a complete review record.
- Local progress save (activities finished and stars) with recovery from damaged files.
- Review workflow, reviewer checklist and `tools/review_report.gd`.
- Automated smoke tests (`tools/smoke_test.gd`) and a screenshot helper.
- Repository documents: README, LICENSE, PRIVACY, SECURITY, CONTRIBUTING, CODE_OF_CONDUCT, decision log.
