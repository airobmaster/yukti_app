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
