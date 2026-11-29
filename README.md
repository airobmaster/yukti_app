# Yukti

> **Question Everything with Yukti!**
> *Think Smart. Explore More. Be Kind.*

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

## Status

**Early development (Milestone 7: Clean Your Room).** The app currently has the Yukti character, an illustrated home with tappable objects, read-aloud narration, local progress saving, a content-review system, and all five games: Wash Your Hands and Brush Your Teeth (step-by-step "what comes next?" games with animated pictures, "Ask Yukti Why?" questions and a grown-ups sources link) Sort the Waste (choose the right bin) and Eat Your Vegetables (build a colourful plate). Clean Your Room (drag things to where they belong). Every game has "Ask Yukti Why?" questions. Nothing in this repository is approved children's content yet.

Features will be listed here as they are built. See the [changelog](CHANGELOG.md) and [decision log](docs/DECISIONS.md).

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
| `scenes/`, `scripts/screens/`, `scripts/ui/` | Screens and shared UI |
| `scripts/character/` | Yukti (vector character) and the slot that fits her into layouts |
| `assets/fonts/` | Fonts and their licences |
| `scripts/core/` | Navigation, local save, content loading and the review gate |
| `data/content/` | All learning content as JSON (nothing is hard-coded in scripts) |
| `tools/` | Tests, review report and screenshot helper |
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
