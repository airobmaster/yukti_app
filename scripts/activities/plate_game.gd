class_name PlateGame
extends Control
## "Build a colourful plate": Yukti asks for something of one colour ("Can you
## find something green?") and the child picks it from three fruit and
## vegetable cards. Each right pick goes onto the plate. Five colours make a
## colourful plate. A wrong pick is never punished (a kind word, then after two
## tries the right card glows). Every food is a fruit or vegetable: nothing is
## called good or bad, and the game makes no nutrition claims.
##
## Driven by the activity data ("colours" and "items"); used by ActivityScreen.
## Choosing uses ListenGate: hover or first tap says "Is it the broccoli?", the
## next tap chooses.

## Emitted when the child taps "Play again"; the activity screen restarts the game.
signal replay_requested

const SHOW_SECONDS := 2.6
const FINISH_SECONDS := 2.2
const CHOICES := 3

## Pauses, in seconds. Variables so tests can run the whole game quickly.
var show_seconds: float = SHOW_SECONDS
var finish_delay: float = FINISH_SECONDS

var progress_dots: ProgressDots
var info_button: InfoButton

var _activity: Dictionary
var _colours: Array
var _items: Array
var _sources: Array
var _plate: FoodPictures.PlatePicture
var _swatch: Control
var _caption: Label
var _slot: CharacterSlot
var _bubble: SpeechBubble
var _cards: HBoxContainer
var _bottom: VBoxContainer
var _end_panel: Control
var _swatch_colour: Color = Color.WHITE
var _index: int = 0
var _tries: int = 0
var _locked: bool = false
var _correct_card: Button
var _correct_item: Dictionary = {}


func _init(activity: Dictionary, sources: Array) -> void:
	_activity = activity
	_colours = activity.get("colours", [])
	_items = activity.get("items", [])
	_sources = sources
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	progress_dots = ProgressDots.new(_colours.size())
	info_button = InfoButton.new()
	info_button.opened.connect(_show_sources)

	# Safety net: a small screen or large text scrolls instead of falling off the bottom.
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

	_bottom = VBoxContainer.new()
	root.add_child(_bottom)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 20)
	_bottom.add_child(_cards)


func _build_stage() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#FFFDF7")
	style.set_corner_radius_all(32)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	panel.add_child(column)
	_plate = FoodPictures.PlatePicture.new()
	_plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_plate.custom_minimum_size = Vector2(300, 150)
	column.add_child(_plate)
	# A colour swatch and its name: the colour is shown, said and written.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	_swatch = Control.new()
	_swatch.custom_minimum_size = Vector2(46, 46)
	_swatch.draw.connect(func() -> void:
		_swatch.draw_circle(_swatch.size / 2.0, 21.0, _swatch_colour, true, -1.0, true)
		_swatch.draw_arc(_swatch.size / 2.0, 21.0, 0.0, TAU, 24, FoodPictures.OUTLINE, 3.0, true))
	row.add_child(_swatch)
	_caption = Label.new()
	_caption.add_theme_font_size_override("font_size", 38)
	_caption.add_theme_color_override("font_color", UiKit.COLOR_TEXT)
	row.add_child(_caption)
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
	_slot.character.gaze_target = null
	_slot.tapped.connect(func() -> void:  # tapping Yukti repeats what she said
		var narrator := get_node_or_null("/root/Narrator")
		if narrator != null:
			narrator.replay())
	if _items.is_empty() or _colours.is_empty():
		_say("Yukti can't find the foods for this game.")
		return
	_ask()


# ------------------------------------------------------------------ the rounds

func _ask() -> void:
	_locked = false
	_tries = 0
	_correct_card = null
	_clear_cards()
	var colour: Dictionary = _colours[_index]
	_swatch_colour = Color(str(colour.get("hex", "#FFFFFF")))
	_swatch.queue_redraw()
	_caption.text = str(colour.get("label", ""))
	var ask_line := str(colour.get("ask", ""))
	var spoken: Array = [{"text": ask_line, "id": NarrationScript.colour_id(_activity.id, colour.id)}]
	if _index == 0 and str(_activity.get("ask_first", "")) != "":
		spoken.push_front({"text": str(_activity.ask_first), "id": NarrationScript.activity_id(_activity.id, "ask_first")})
	_bubble.visible = true
	_bubble.set_text(ask_line)
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null:
		narrator.speak_all(spoken)
	_slot.character.show_mood("curious")
	_look_at_stage()
	for item in _choices_for(str(colour.id)):
		var card := _make_card(item)
		if item.colour == colour.id:
			_correct_card = card
			_correct_item = item
		_cards.add_child(card)


## One food of the asked colour plus two of other colours, shuffled.
func _choices_for(colour_id: String) -> Array:
	var right: Array = []
	var others: Array = []
	for item in _items:
		if item.colour == colour_id:
			right.append(item)
		else:
			others.append(item)
	right.shuffle()
	others.shuffle()
	var choices: Array = [right[0]]
	for item in others.slice(0, CHOICES - 1):
		choices.append(item)
	choices.shuffle()
	return choices


func _make_card(item: Dictionary) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(0, 150)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_ALL
	card.accessibility_name = str(item.get("label", ""))
	_style_card(card, false)
	var inner := VBoxContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 0)
	card.add_child(inner)
	var picture := FoodPictures.FoodPicture.new(str(item.id))
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(picture)
	var label := Label.new()
	label.text = str(item.get("label", ""))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", UiKit.COLOR_TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(label)
	ListenGate.attach(card, NarrationScript.option_text(item), NarrationScript.option_id(str(_activity.id), str(item.id)), _on_card.bind(item, card), true)
	return card


func _style_card(card: Button, glowing: bool) -> void:
	card.add_theme_stylebox_override("normal", _box(Color("#FFF6CC") if glowing else Color.WHITE, Color("#FDC90A") if glowing else UiKit.COLOR_PRIMARY, 10 if glowing else 4))
	card.add_theme_stylebox_override("hover", _box(Color("#F1ECFA"), UiKit.COLOR_PRIMARY, 4))
	card.add_theme_stylebox_override("pressed", _box(Color("#E2D9F4"), UiKit.COLOR_PRIMARY, 4))
	card.add_theme_stylebox_override("disabled", _box(Color("#EEEAE0"), Color("#C9C0AE"), 3))


func _box(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(26)
	box.set_content_margin_all(8)
	return box


func _on_card(item: Dictionary, card: Button) -> void:
	if _locked:
		return
	if item.colour == _colours[_index].id:
		_correct(item, card)
	else:
		_wrong(card)


func _correct(item: Dictionary, card: Button) -> void:
	_locked = true
	for child in _cards.get_children():
		(child as Button).disabled = true
	card.modulate = Color("#CFF5D0")
	progress_dots.set_filled(_index + 1)
	_plate.add_food(str(item.id))
	_say(str(item.get("say", "")), NarrationScript.item_say_id(_activity.id, item.id))
	_slot.character.show_mood("explaining" if _index % 2 == 0 else "cheering")
	_slot.character.hop()
	_look_at_stage()
	await _pause(show_seconds)
	await _wait_for_narration(6.0)  # never cut her off mid-sentence
	if not is_inside_tree():
		return
	_index += 1
	if _index >= _colours.size():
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
		_style_card(_correct_card, true)
		_say(_line("sequence_hint", "Try the glowing card!"), NarrationScript.line_id("sequence_hint"))
	await _pause(1.4)
	if is_inside_tree() and not _locked:
		_slot.character.show_mood("curious")


# ---------------------------------------------------------------- the ending

func _finish() -> void:
	_clear_cards()
	progress_dots.set_filled(_colours.size())
	SaveStore.complete_activity(str(_activity.id), 1)
	_caption.text = ""
	_swatch.visible = false
	_say(str(_activity.get("finish_line", "")), NarrationScript.activity_id(_activity.id, "finish_line"))
	_slot.character.show_mood("done")
	_slot.character.hop()
	await _pause(finish_delay)
	await _wait_for_narration(6.0)
	if not is_inside_tree():
		return
	var panel := EndPanel.new(str(_activity.id), not ContentStore.questions_for_activity(str(_activity.id)).is_empty())
	panel.replay_pressed.connect(func() -> void: replay_requested.emit())
	_end_panel = panel
	_cards.add_child(panel)
	_slot.character.gaze_target = null


# -------------------------------------------------------------------- helpers

func _say(text: String, narration_id: String = "") -> void:
	_bubble.visible = text != ""
	_bubble.set_text(text)
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null and text != "":
		narrator.speak(text, narration_id)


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
	_slot.character.gaze_target = _plate.get_global_rect().get_center()


func _show_sources() -> void:
	var sheet := SourceSheet.new(str(_activity.get("grown_ups_text", "")), _sources, ContentStore.include_drafts and ContentStore.is_draft(_activity))
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	host.add_child(sheet)


## Waits without risking a call on a freed game (the Timer is a child).
func _pause(seconds: float) -> void:
	var timer := Timer.new()
	timer.one_shot = true
	add_child(timer)
	timer.start(seconds)
	await timer.timeout
	timer.queue_free()
