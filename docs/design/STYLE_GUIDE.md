# Yukti visual style guide (v0.1)

Status: working draft for the MVP. Source of truth for colours and sizes in code is `scripts/ui/ui_kit.gd`; for the character it is `scripts/character/yukti_character.gd`.

## Origin and rights (read first)
- The character concept board (`yukti_character_board_reference.png`) was made with an **AI image tool (tool name not yet recorded)**. It is a **reference only** and is not used in the game.
- The in-game Yukti is an **original vector re-creation** drawn in code, following the board's silhouette, colours and traits.
- **Open risk:** the underlying character *design* derives from AI-generated concept art. Ownership of such output is unclear in many jurisdictions and depends on the tool's terms. Record the tool and its terms in `THIRD_PARTY_NOTICES.md`, and get legal advice before relying on Yukti as a registered brand or character. Commissioning an illustrator to finalise the design would remove this uncertainty.

## Style
Flat 2D vector. Solid fills, almost no shading, rounded shapes, big eyes, few small details (nothing that disappears at phone size). Yukti and the home scene get a thin antialiased edge only; there are no outlines.

**Game pictures** (the things to sort, foods, toys, bins and places, and the cards on the Journal) are flat fills with a thin brand-purple outline (`#5C3BA6`) so they read clearly on white cards. They are drawn in code (`WastePictures`, `FoodPictures`, `RoomPictures`, `Glyphs`) as placeholders an illustrator can replace; the ids are the stable API.

## Palette
Sampled from the character board, then adjusted for flat use.

| Role | Hex | Notes |
|---|---|---|
| Brand purple (titles, buttons) | `#5C3BA6` | White text on it: 8.0:1 |
| Button pressed | `#46297F` | White text: 11.1:1 |
| Page background (cream) | `#FFF4DC` | |
| Body text | `#2B2B3A` | On cream 12.7:1 |
| Teal (shirt) | `#14B8B0` | **Do not put white text on it (2.5:1).** Use for art only |
| Yellow (star, reward) | `#FDC90A` | Dark text on it: 9.0:1 |
| Pink (ties, shoes, accents) | `#F9527F` | |
| Blue (jeans, cuffs) | `#2F5BA6`, `#5A91C5` | |
| Orange (warm accents) | `#F5AB5F` | |
| Skin | `#F7A26B` | Shade `#E58A52` |
| Hair | `#3A1A12` | |

Rules: never rely on colour alone to carry meaning (add shape, icon or text). Keep text at 7:1 or better on its background.

## Typography
- **Fredoka**, medium weight (SIL Open Font License; licence file in `assets/fonts/`). Rounded, friendly, clear letterforms.
- Sizes at the 1280 x 720 reference: title 100, heading 56, body 36, small labels 24 (minimum).
- Language: English only for now. Fredoka covers Latin only; choose a font with the needed scripts before adding other languages.

## Layout and touch
- Reference canvas 1280 x 720, landscape; layout grows to wider and taller screens (stretch mode "expand").
- Minimum touch target **96 px high x 280 px wide** for buttons; scene objects at least 120 x 100.
- One clear primary action per screen. Back is always top-left. On Home the top-right holds the stars, Ask Yukti Why? (a padlock until a game is finished) and My Journal.
- Secondary buttons (Previous, Next, All questions, All games and the end-of-game row) are 72 to 96 px high, a little under the 96 px rule; they need testing with small fingers on a phone.
- Buttons carry a small picture as well as words (play, back, book, replay, tick, star, speech bubble, list, arrows, padlock) so children who cannot read yet can tell what they do. A speech bubble, not a question mark, marks Ask Yukti Why?: the words already end in "?".
- Keep key content out of the outer 48 px (safe-area handling is still to do).

## Yukti
Curious, kind, brave, funny, logical. About 6 years old, twin ponytails with pink ties, teal star T-shirt, rolled blue capris, pink sneakers with white soles, gold earrings, pink wristband.

**Expressions (10):** happy, curious, surprised, thinking, oops, excited, concerned, proud, giggle, determined. Each must differ clearly in eyes, brows *and* mouth so a 4-year-old can read it. The board's "confused" is covered by *oops*; add *funny* and *brave* variations from usability feedback.

**Poses (8):** idle, hips, point, wave, celebrate, think, shrug, namaste (palms pressed together, with a small bow).

**Right-handed.** Facing us, her right hand is on the screen's left. Every one-handed action (point, wave, think) uses that hand; the wristband is on her left wrist.

**Moods (pose + expression pairings, 10):** resting, greeting, namaste (the Title screen greeting), explaining, thinking, done, cheering, oops, curious, determined. Game code uses these (`show_mood`) so she always looks consistent: *thinking* = Think pose + Thinking face; *done* (finishing an activity) = Celebrate pose + Proud face, plus a hop.

**Hands:** relaxed (palm and thumb), open (fingers fanned, for waving, cheering and shrugging), point (index finger, thumb tucked) and fist (for the chin in the Think pose). The forearm and hand are always drawn in front of the sleeve.

**Alive-ness:** her eyes follow the pointer (or a `gaze_target`) once the child has touched the screen; an emotion with its own gaze (thinking looks up, oops looks down) overrides this. While standing idle she fidgets every 6 to 10 seconds: look around, tilt her head, or tap a foot. She never fidgets during other poses.

**Layering rule:** the hair behind the head is a cap above the cheeks only, so no hair ever shows below or around the face; the ponytails hinge at the ties and sway slightly.

**Motion (kept small on purpose):** blink, gentle breathing, ponytail sway, wave, hop when tapped or rewarded, eye-following and idle fidgets. **Reduce motion** (grown-ups area, saved on the device) stops all of it: no blinking, bobbing, waving, hopping, eye-following or fidgeting; poses and expressions simply change. It applies when a screen opens.

**Not needed for the MVP:** walk, run, jump cycles; side and back views; a skeletal rig.

**Replacement contract.** Final illustrated art can replace the drawing without changing the game code, as long as it provides the same names: expressions and poses listed above, set through `set_expression()`, `set_pose()`, `show_state()` and `hop()`.

## Characterisation rules
- She asks, notices and reasons; she never lectures or scolds.
- Mistakes get *oops* or *concerned*, never anything that reads as disappointment in the child.
- No frightening or graphic imagery in any scene.

## Scenes
Home is one illustrated space with five tappable objects (toy box, table, mirror shelf, sink, bins), one for each game. Each shows a readable label and a star badge once finished. Objects are drawn in code as placeholders (`scripts/screens/home_stage.gd`); a finished background and props can replace them later.

## Still to decide
Final character design and ownership (see above), sound and music direction, safe-area margins for notches. Not yet checked: whether eye-following and fidgets suit children who find movement distracting (usability sessions should look at this; the Reduce motion setting is the safety valve).
