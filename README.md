# Yukti

> **Question Everything with Yukti!**
> *Think Smart. Explore More. Be Kind.*

<p align="center">
  <img src="docs/design/screenshots/title.png" alt="The Yukti title screen: Yukti with her hands pressed together in greeting, the game name and its tagline" width="720">
</p>

Yukti is a learning game for children aged 4–6 that explains **why** everyday habits, safety practices and kind behaviour matter, rather than only telling children what to do.

## Objective

Children often learn rules without learning the reasons behind them. Yukti, a curious and kind character, plays through small everyday situations with the child. She asks questions, notices details and learns alongside them. The goal is for children to:

- **Understand the reason** behind a habit, not just repeat it.
- **Stay curious**: every question is welcome, and none is silly.
- **Connect play to real life** with safe, practical things to try away from the screen.
- **Feel good about trying**: mistakes are explored, never punished.

### Principles

- Explain WHY, not just WHAT.
- Gentle, non-shaming feedback; rewards recognise effort and curiosity, not speed or streaks.
- Content is written for young children and **reviewed by a person** before it reaches them.
- Private by design: works offline, needs no account and collects no personal data.

## Meet Yukti

The game is named after its main character. **Yukti** is a curious, kind, brave and funny six-year-old who plays through small everyday situations with the child. She asks questions, notices details and learns alongside them; she never lectures or scolds, and a mistake gets a kind word, never disappointment. She wears twin ponytails with pink ties, a teal star T-shirt, rolled blue trousers and pink sneakers, and she is right-handed.

She can show ten expressions and eight poses, blink, breathe, wave, follow the child's finger with her eyes and hop when pleased. All of that stops when a grown-up turns on "Reduce motion". On the Title screen she greets the child with a namaste and a wave.

See the [style guide](docs/design/STYLE_GUIDE.md) for her design rules and the open question about the rights to her original concept art.

## Screens

<table>
  <tr>
    <td><img src="docs/design/screenshots/home.png" alt="Home: Yukti's room, with one object for each game" width="380"></td>
    <td><img src="docs/design/screenshots/game_sort_waste.png" alt="Sort the Waste: choosing a bin for a banana peel" width="380"></td>
  </tr>
  <tr>
    <td align="center">Home: tap an object to play its game</td>
    <td align="center">A game: Sort the Waste</td>
  </tr>
  <tr>
    <td><img src="docs/design/screenshots/ask_why.png" alt="Ask Yukti Why?: a question for the child to ask" width="380"></td>
    <td><img src="docs/design/screenshots/journal.png" alt="My Journal: a card with stars for each game and a path through the stages" width="380"></td>
  </tr>
  <tr>
    <td align="center">Ask Yukti Why?</td>
    <td align="center">My Journal</td>
  </tr>
</table>

Screenshots are from a desktop build with placeholder art; see `tools/screenshot.gd`.

## Status

**Early development.** All five games, the Journal, read-aloud narration and the content-review system are built and playable. **Nothing in this repository is approved children's content yet**: every activity, question and line is a draft that needs specialist review, so a release build (which shows only approved content) would currently show nothing. It has been tested on a desktop only, not yet on an Android device or with children.

See the [changelog](CHANGELOG.md) and [decision log](docs/DECISIONS.md) for how it got here.

## Features

**Games** (each ends with stars and "Ask Yukti Why?"; all use gentle, non-punishing feedback)

| Game | What the child does |
|---|---|
| Wash Your Hands | "What comes next?" through the 10 steps of washing hands, with an animated picture for each step |
| Brush Your Teeth | The same, for a 7-step brushing routine |
| Sort the Waste | Puts seven things in the right bin: recycling, food waste or rubbish |
| Eat Your Vegetables | Builds a colourful plate by finding a fruit or vegetable of each colour |
| Clean Your Room | Puts six things where they belong, by dragging them or by tapping the thing and then the place |

**Ask Yukti Why?** is its own page, opened from Home once a game is finished. The child picks a finished game, then a question, then hears the full question and its answer (with previous and next arrows). Only questions of finished games are offered, and there is no free-text input: children cannot type anything.

**Stars** reward effort, not speed: 1 for finishing a game, 2 for asking Yukti why, 3 for trying the idea for real. **My Journal** is a picture sticker book with each game's stars and a path through four stages (Starter, Explorer, Helper, Superstar).

**For children who cannot read yet**
- Yukti reads everything aloud (on by default; a grown-up can turn it off). Choices are read too: hover with a mouse, or tap once on a touchscreen and tap again to choose.
- Buttons and topics have pictures as well as words.
- Text-to-speech is used for now; recorded voice can replace it later (see [recording](docs/audio/RECORDING.md)).

**For grown-ups**
- A "For grown-ups" page (from the Title screen) with settings for read aloud, voice, pitch and reduced motion.
- A game's "i" button, pressed and held, shows where its content comes from and can open the source page in the browser.

**Content and safety**
- All learning content is JSON in `data/content/`, tagged by region (UK first, India planned) and by who must review it.
- A review gate: only `approved` content ships in release builds; drafts show only in debug builds. See the [review workflow](docs/REVIEW_WORKFLOW.md).

**Private by design:** works offline, no account, no analytics, no personal data. Only which games are finished, the stars and the grown-ups' settings are saved, on the device. See [privacy](PRIVACY.md).

## Getting started

Requires **Godot 4.7.2** (Standard edition, not .NET).

1. Open Godot, choose **Import**, and select `project.godot`.
2. Press **F5** to run.

Command-line checks (no editor needed):

```
godot --headless --path . --import                   # once after a fresh clone
godot --headless --path . -s tools/smoke_test.gd     # automated tests; exit code 0 = pass
godot --headless --path . -s tools/review_report.gd  # review status, what each reviewer role still owes, broken links
godot --headless --path . -s tools/import_kb.gd -- --dry  # check the knowledge-base importer (drop --dry to write the JSON)
godot --headless --path . -s tools/recording_script.gd  # export every spoken line for recording; add -- --check to see what is not recorded
```

Visual checks (need a window, so no `--headless`):

```
godot --path . --resolution 1920x1200 -s tools/screenshot.gd -- ./shots          # every screen
godot --path . --resolution 1800x1000 -s tools/character_sheet.gd -- sheet.png   # all expressions and poses
godot --path . --resolution 1800x1100 -s tools/animation_sheet.gd -- frames.png   # the handwashing animations
```
In a debug build the Title screen also has a "Character gallery (dev)" button.

## Project layout

| Path | Purpose |
|---|---|
| `scenes/`, `scripts/screens/`, `scripts/ui/` | Screens (Title, Home, Activity, Ask Yukti Why?, Journal, Grown-ups) and shared UI |
| `scripts/activities/` | The five games and their vector pictures |
| `scripts/character/` | Yukti (vector character) and the slot that fits her into layouts |
| `assets/fonts/` | Fonts and their licences |
| `scripts/core/` | Navigation, local save, content loading and the review gate |
| `data/content/` | All learning content as JSON (nothing is hard-coded in scripts) |
| `tools/` | Tests, review report, knowledge-base importer, recording script and screenshot helpers |
| `docs/` | Decision log, review workflow, planning documents |

## Documentation

- [Knowledge base structure and how to extend it](docs/content/KNOWLEDGE_BASE.md)
- [Content review workflow](docs/REVIEW_WORKFLOW.md)
- [Narration and recording](docs/audio/RECORDING.md)
- [Decision log](docs/DECISIONS.md)
- [Privacy](PRIVACY.md)
- [Contributing](CONTRIBUTING.md) · [Security and safety reports](SECURITY.md) · [Code of conduct](CODE_OF_CONDUCT.md)

## Licence

Copyright (c) 2026 Rakesh Velayudhan @ AIRA. **All rights reserved.** This repository is private and no licence is granted to use, copy, modify or distribute any part of it. See [LICENSE](LICENSE).
