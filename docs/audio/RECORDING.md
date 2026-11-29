# Narration: text-to-speech now, recordings later

Most children aged 4-6 cannot read yet, so Yukti **reads her words aloud by default** (a grown-up can turn this off for children who read, in the For grown-ups area). The words always stay on screen too: for readers, for deaf and hard-of-hearing children, and for the parent playing alongside. The game must also stay playable muted: pictures, animations and picture buttons carry the meaning.

## How it works today
- `Narrator` (autoload) uses the device's text-to-speech voice, preferring British English, then any English voice. If the device has no voice, the game stays silent and shows words only.
- Every line has a stable id (`NarrationScript`): `line.<id>`, `act.<activity>.<field>`, `step.<activity>.<step>`, `q.<question>`, `a.<question>`, `r.<question>`, plus `opt.` (choice cards, "Is it ...?"), `item.` and `itemsay.` (a thing to sort or tidy, and its explanation), `bin.` (a bin or place), `colour.` (a colour prompt) and `btn.` (button labels). The script currently has about 220 lines.
- Tapping Yukti or her speech bubble (it shows a small speaker picture) says the line again.
- Yukti waits to finish a sentence before the next round starts.

**Check on real devices:** voice quality, accent and pronunciation vary between phones. Some Android text-to-speech engines may download voices or use the network; confirm on the target devices that nothing is sent anywhere you did not intend.

## Moving to a recorded human voice (when you decide)
1. **Only record approved lines.** Export the script: `godot --headless --path . -s tools/recording_script.gd` writes `docs/audio/recording_script.csv` (id, kind, status, word count, exact text, suggested file name, text fingerprint). Lines marked `draft` may still change.
2. **Record** each line exactly as written, in the voice and accent you choose (UK English first; an Indian-English set can follow with the India content). Short lines, calm pace, friendly.
3. **Save** as `.ogg` in `assets/audio/narration/`, named by id (e.g. `step.wash_hands.wet.ogg`).
4. **Register it:** `godot --headless --path . -s tools/recording_script.gd -- --register step.wash_hands.wet step.wash_hands.wet.ogg`. This stores the file name and a fingerprint of the text in `assets/audio/narration/manifest.json`.
5. The game plays a recording only while the line's text is unchanged. If a reviewer edits the wording, that line falls back to text-to-speech until it is re-recorded. `... -- --check` lists missing and out-of-date recordings (exit code 1 if any are out of date).

No game code changes are needed to switch from text-to-speech to recordings, and you can mix them (record the most important lines first).

## The voice
- No phone or computer ships a real child voice. The default is Heera when the device has it (the chosen voice), otherwise a female English voice, at a raised pitch ("Child-like"); grown-ups can change the voice and pitch in the For grown-ups area, and each press plays a sample. The choice is saved by voice name, so it is per device.
- A recorded voice can replace this later. If you want a young-sounding recording, an adult voice actor who sounds young is usual; recording a real child needs careful consent, safeguarding and rights arrangements, so decide that deliberately.

## Choices are read aloud too
A child who cannot read cannot tell what the picture cards, the Ask Yukti Why questions or the objects in the room say, so they are read aloud as well (`ListenGate`):
- **Mouse:** hovering reads it; clicking chooses. A hover never cuts Yukti off: if she is mid-sentence it waits, then she reads the choice the pointer is on at that moment (nothing if it has left). Moving to another choice cuts the first choice short.
- **Ask Yukti Why?:** its own page in three steps (finished games, then that game's questions, then the answer). A chosen question opens its answer with everything else hidden, so no other question is read while the answer plays. Yukti always reads the **whole question again**, then the answer, then the try-it idea (the child may have heard only part of it on hover). "All questions" stops Yukti and shows the list; the Previous and Next arrows open the neighbouring question.
- **The games:** the picture cards (Is it the broccoli?), the bins and places (Does it go in the toy box?) and the things in the room (their names) are read the same way. In Clean Your Room a drag is a deliberate action: it is never held up while Yukti talks.
- **Not read:** the Back button (its arrow is enough).
- **Touch:** the first tap says it ("Is it wet hands?") and highlights it; a second tap on the same one chooses. There is no hover on a touchscreen, so this is the equivalent.
- With Read aloud off, or no voice on the device, one tap chooses at once.
- So a child who cannot read learns what to do: a green "tick, Tap again" badge appears on the highlighted choice, and for the first 3 touches of a session Yukti adds "Tap again if it's this one!" (`line.tap_again`).
A step can set its own wording with an `ask` field; otherwise it is "Is it <label>?". All of these lines are in `docs/audio/recording_script.csv`.

## Writing for young listeners
- Prompts and instructions: short, familiar words, one idea per sentence. The test `tools/smoke_test.gd` fails if a Yukti line is over 10 words or an activity prompt over 8.
- Health explanations can be a little longer because they are listened to, but keep them to one or two short sentences and have a specialist review the spoken wording, not only the text.
