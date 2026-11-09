# Contributing

Yukti is currently a private project; this document sets the working rules for anyone who joins.

## Setup
Install Godot **4.7.2** (Standard) and follow "Getting started" in the [README](README.md).

## Before you open a change
1. Run `godot --headless --path . -s tools/smoke_test.gd` and make sure it passes.
2. Run `godot --headless --path . -s tools/review_report.gd` if you touched `data/content/`.
3. Add or update a test when you change behaviour in `scripts/core/`.

## Conventions
- GDScript with type hints; one focused script per screen or system.
- Keep layers separate: game (scenes/UI), knowledge (questions/answers), content (JSON, media), progress (save).
- No hard-coded learning text in scripts; put it in `data/content/`.
- Prefer the simplest design. Do not build a generic framework before a second real use case exists.
- Branch names: `feature/<short-name>`, `fix/<short-name>`, `content/<short-name>`. Commits: short imperative summary.

## Content changes
Every change to wording or facts must follow the [review workflow](docs/REVIEW_WORKFLOW.md). **Never mark your own content `approved`**: the reviewer sets that, and health and safety items need sources.

## Privacy and safety
No new data collection, network access, accounts, analytics, voice or AI services without a written assessment (see [PRIVACY.md](PRIVACY.md)). Do not commit children's personal information or session recordings.
