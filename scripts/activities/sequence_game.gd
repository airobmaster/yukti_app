class_name SequenceGame
extends Control
## "What comes next?": the child chooses the next step of a routine from three
## picture cards. A wrong pick is never punished: Yukti gently says to look
## again and, after two tries, points at the right card. Each correct step
## plays its animation. At the end the child can play again, finish, or open
## "Ask Yukti Why?" (its own screen). Stars reward finishing (1), curiosity (2)
## and trying it for real (3), never speed or perfection.
##
## Driven entirely by the activity's data (steps, lines, linked questions), so
## Brush Your Teeth can reuse it. Used by ActivityScreen.

## Emitted when the child taps "Play again"; the activity screen restarts the game.
signal replay_requested

const SHOW_SECONDS := 3.4
const FINISH_SECONDS := 2.2
const CHOICES := 3

## Pauses, in seconds. Variables so tests can run the whole game quickly.
var show_seconds: float = SHOW_SECONDS
var finish_delay: float = FINISH_SECONDS

var progress_dots: ProgressDots
var info_button: InfoButton

var _activity: Dictionary
var _steps: Array
var _sources: Array
var _stage: StepAnimation
var _caption: Label
var _slot: CharacterSlot
var _bubble: SpeechBubble
var _cards: HBoxContainer
var _end_panel: Control
var _index: int = 0
var _tries: int = 0
var _locked: bool = false
var _correct_card: Button


func _init(activity: Dictionary, sources: Array) -> void:
	_activity = activity
	_steps = activity.get("steps", [])
	_sources = sources
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	progress_dots = ProgressDots.new(_steps.size())
	info_button = InfoButton.new()
	info_button.opened.connect(_show_sources)

	# Safety net: if text is large or the screen small, the whole game scrolls
	# instead of anything falling off the bottom.
	var outer := ScrollContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(outer)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 18)
	outer.add_child(root)

	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 24)
	root.add_child(middle)

	middle.add_child(_build_stage())
	middle.add_child(_build_yukti_column())

	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 20)
	root.add_child(_cards)


func _build_stage() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(32)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	panel.add_child(column)
	_stage = _new_picture()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size = Vector2(300, 150)
	column.add_child(_stage)
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 30)
	_caption.add_theme_color_override("font_color", UiKit.COLOR_TEXT)
	column.add_child(_caption)

	return panel


func _build_yukti_column() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(380, 0)
	column.add_theme_constant_override("separation", 8)
	_bubble = SpeechBubble.new("", 360.0, SpeechBubble.Tail.DOWN_LEFT)
	_bubble.font_size = 30
	_bubble.set_tappable(true)  # tap to hear it again
	_bubble.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_bubble)
	_slot = CharacterSlot.new()
	_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot.custom_minimum_size = Vector2(0, 140)
	column.add_child(_slot)
	return column


func _ready() -> void:
	var store := get_node_or_null("/root/SaveStore")
	if store != null and store.get("reduced_motion") == true:
		_stage.animated = false
	_slot.character.gaze_target = null
	_slot.tapped.connect(func() -> void:  # tapping Yukti repeats what she said
		var narrator := get_node_or_null("/root/Narrator")
		if narrator != null:
			narrator.replay())
	if _steps.is_empty():
		_say("Yukti can't find the steps for this game.")
		return
	_ask()


# ------------------------------------------------------------------ the rounds

func _ask() -> void:
	_locked = false
	_tries = 0
	_correct_card = null
	_clear_cards()
	var step: Dictionary = _steps[_index]
	_stage.show_step("ready")
	_caption.text = ""
	if _index == 0 and str(_activity.get("ask_first", "")) != "":
		_say(str(_activity.ask_first), NarrationScript.activity_id(_activity.id, "ask_first"))
	else:
		_say(_line("sequence_ask", "What comes next?"), NarrationScript.line_id("sequence_ask"))
	_slot.character.show_mood("curious")
	_look_at_stage()
	for choice in _choices_for(_index):
		var card := _make_card(choice)
		if choice.id == step.id:
			_correct_card = card
		_cards.add_child(card)


## The right step plus up to two others, shuffled. Others are later steps
## where possible (earlier steps if the routine is nearly over).
func _choices_for(index: int) -> Array:
	var pool: Array = []
	for i in range(index + 1, _steps.size()):
		pool.append(_steps[i])
	if pool.size() < CHOICES - 1:
		for i in range(index - 1, -1, -1):
			pool.append(_steps[i])
	pool.shuffle()
	var choices: Array = [_steps[index]]
	for item in pool.slice(0, CHOICES - 1):
		choices.append(item)
	choices.shuffle()
	return choices


func _make_card(step: Dictionary) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(0, 140)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_ALL
	card.accessibility_name = str(step.get("label", step.get("text", "")))
	card.add_theme_stylebox_override("normal", _card_style(Color.WHITE, UiKit.COLOR_PRIMARY, 4))
	card.add_theme_stylebox_override("hover", _card_style(Color("#F1ECFA"), UiKit.COLOR_PRIMARY, 4))
	card.add_theme_stylebox_override("pressed", _card_style(Color("#E2D9F4"), UiKit.COLOR_PRIMARY, 4))
	card.add_theme_stylebox_override("disabled", _card_style(Color("#EEEAE0"), Color("#C9C0AE"), 3))
	var inner := VBoxContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 0)
	card.add_child(inner)
	var picture := _new_picture()
	picture.preview = true
	picture.show_step(str(step.get("anim", "ready")))
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.custom_minimum_size = Vector2(0, 80)
	inner.add_child(picture)
	var label := Label.new()
	label.text = str(step.get("label", step.get("text", "")))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", UiKit.COLOR_TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(label)
	# Hover (mouse) or first tap (touch) lets Yukti ask "Is it ...?"; a second tap chooses.
	ListenGate.attach(card, NarrationScript.option_text(step), NarrationScript.option_id(str(_activity.id), str(step.id)), _on_card.bind(step, card), true)
	return card


func _card_style(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(26)
	box.set_content_margin_all(8)
	return box


func _on_card(step: Dictionary, card: Button) -> void:
	if _locked:
		return
	if step.id == _steps[_index].id:
		_correct(step, card)
	else:
		_wrong(card)


func _correct(step: Dictionary, card: Button) -> void:
	_locked = true
	for child in _cards.get_children():
		(child as Button).disabled = true
	card.modulate = Color("#CFF5D0")
	progress_dots.set_filled(_index + 1)
	_stage.show_step(str(step.get("anim", "ready")))
	_caption.text = str(step.get("text", ""))
	_say(str(step.get("say", step.get("text", ""))), NarrationScript.step_id(_activity.id, step.id))
	_slot.character.show_mood("explaining" if _index % 2 == 0 else "cheering")
	_slot.character.hop()
	_look_at_stage()
	await _pause(show_seconds)
	await _wait_for_narration(6.0)  # never cut her off mid-sentence
	if not is_inside_tree():
		return
	_index += 1
	if _index >= _steps.size():
		_finish()
	else:
		_ask()


func _wrong(card: Button) -> void:
	_tries += 1
	card.disabled = true
	_say(_line("sequence_oops", "Hmm, try another one!"), NarrationScript.line_id("sequence_oops"))
	_slot.character.show_mood("oops")
	if _tries >= 2 and _correct_card != null:
		# After two tries, point at the right card. No penalty, no counting.
		_correct_card.add_theme_stylebox_override("normal", _card_style(Color("#FFF6CC"), Color("#FDC90A"), 10))
		_say(_line("sequence_hint", "Try the glowing card!"), NarrationScript.line_id("sequence_hint"))
	await _pause(1.4)
	if is_inside_tree() and not _locked:
		_slot.character.show_mood("curious")


# ---------------------------------------------------------------- the ending

func _finish() -> void:
	_clear_cards()
	progress_dots.set_filled(_steps.size())
	SaveStore.complete_activity(str(_activity.id), 1)
	_stage.show_step("clean")
	_caption.text = ""
	_say(str(_activity.get("finish_line", "")), NarrationScript.activity_id(_activity.id, "finish_line"))
	_slot.character.show_mood("done")
	_slot.character.hop()
	await _pause(finish_delay)
	await _wait_for_narration(6.0)
	if not is_inside_tree():
		return
	_show_end_panel()


func _show_end_panel() -> void:
	var panel := HBoxContainer.new()
	panel.add_theme_constant_override("separation", 16)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_panel = panel
	var stars := ProgressDots.new(3, "star")
	stars.set_filled(maxi(SaveStore.stars_for(str(_activity.id)), 1))
	panel.add_child(stars)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(spacer)
	if not ContentStore.questions_for_activity(str(_activity.id)).is_empty():
		panel.add_child(_end_button("Ask Yukti Why?", "speech", "ask_why", 330.0, func() -> void: SceneNav.go("why", {"activity_id": str(_activity.id)})))
	panel.add_child(_end_button("Play again", "replay", "play_again", 230.0, func() -> void: replay_requested.emit()))
	panel.add_child(_end_button("All done", "tick", "all_done", 200.0, func() -> void: SceneNav.go("home")))
	_cards.add_child(panel)
	_slot.character.gaze_target = null


func _end_button(text: String, glyph: String, key: String, width: float, action: Callable) -> Button:
	var button := GlyphButton.new(glyph, 40.0)
	button.text = text
	button.custom_minimum_size = Vector2(width, 84)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(action)
	ListenGate.attach(button, NarrationScript.BUTTONS[key], NarrationScript.button_id(key), Callable(), false)
	return button


# -------------------------------------------------------------------- helpers

## Show Yukti's line in her bubble and read it aloud. `narration_id` comes from
## NarrationScript so a later recording lines up with the right text.
func _say(text: String, narration_id: String = "") -> void:
	_bubble.visible = text != ""
	_bubble.set_text(text)
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null and text != "":
		narrator.speak(text, narration_id)


## Give her time to finish a sentence before the next round starts (but never
## wait forever if something goes wrong).
func _wait_for_narration(max_seconds: float) -> void:
	var narrator := get_node_or_null("/root/Narrator")
	var waited := 0.0
	while narrator != null and narrator.is_speaking() and waited < max_seconds:
		await _pause(0.2)
		waited += 0.2
		if not is_inside_tree():
			return


func _line(line_id: String, fallback: String) -> String:
	var text := ContentStore.line(line_id)
	return text if text != "" else fallback


func _clear_cards() -> void:
	for child in _cards.get_children():
		child.queue_free()


func _look_at_stage() -> void:
	_slot.character.gaze_target = _stage.get_global_rect().get_center()


func _show_sources() -> void:
	var sheet := SourceSheet.new(str(_activity.get("grown_ups_text", "")), _sources, ContentStore.include_drafts and ContentStore.is_draft(_activity))
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	host.add_child(sheet)


## Waits without risking a call on a freed game: the Timer is a child, so if
## the child presses Back mid-pause the timer disappears with the game.
func _pause(seconds: float) -> void:
	var timer := Timer.new()
	timer.one_shot = true
	add_child(timer)
	timer.start(seconds)
	await timer.timeout
	timer.queue_free()


## The picture that shows each step. The activity's "animation" field picks it.
func _new_picture() -> StepAnimation:
	match str(_activity.get("animation", "hands")):
		"teeth":
			return TeethAnimation.new()
		_:
			return HandsAnimation.new()
