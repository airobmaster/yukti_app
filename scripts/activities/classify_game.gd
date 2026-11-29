class_name ClassifyGame
extends Control
## "Which bin does it go in?": Yukti shows one thing at a time and the child
## chooses one of the bins. A wrong bin is never punished: Yukti gently says to
## try another one and, after two tries, the right bin glows. A right bin gets
## a short explanation. Like SequenceGame it is driven by the activity data
## ("bins" and "items") and used by ActivityScreen.
##
## Choosing uses ListenGate: hovering a bin (mouse) or the first tap (touch)
## makes Yukti ask "Does it go in the recycling bin?"; the next tap chooses.

## Emitted when the child taps "Play again"; the activity screen restarts the game.
signal replay_requested

const SHOW_SECONDS := 3.0
const FINISH_SECONDS := 2.2

## Pauses, in seconds. Variables so tests can run the whole game quickly.
var show_seconds: float = SHOW_SECONDS
var finish_delay: float = FINISH_SECONDS

var progress_dots: ProgressDots
var info_button: InfoButton

var _activity: Dictionary
var _items: Array
var _bins: Array
var _sources: Array
var _picture: WastePictures.ItemPicture
var _caption: Label
var _slot: CharacterSlot
var _bubble: SpeechBubble
var _bin_row: HBoxContainer
var _bin_buttons: Dictionary = {}  # bin id -> Button
var _bottom: VBoxContainer
var _end_panel: Control
var _index: int = 0
var _tries: int = 0
var _locked: bool = false
var _correct_bin: String = ""


func _init(activity: Dictionary, sources: Array) -> void:
	_activity = activity
	_bins = activity.get("bins", [])
	_items = (activity.get("items", []) as Array).duplicate()
	_items.shuffle()  # a different order each time
	_sources = sources
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	progress_dots = ProgressDots.new(_items.size())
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
	_bin_row = HBoxContainer.new()
	_bin_row.add_theme_constant_override("separation", 20)
	_bottom.add_child(_bin_row)
	for bin in _bins:
		var button := _make_bin(bin)
		_bin_buttons[str(bin.id)] = button
		_bin_row.add_child(button)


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
	_picture = WastePictures.ItemPicture.new()
	_picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_picture.custom_minimum_size = Vector2(300, 150)
	column.add_child(_picture)
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 38)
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


func _make_bin(bin: Dictionary) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 150)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.accessibility_name = str(bin.get("label", ""))
	_style_bin(button, false)
	var inner := VBoxContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 0)
	button.add_child(inner)
	var picture := WastePictures.BinPicture.new(str(bin.id), Color(str(bin.get("color", "#3F7FBF"))))
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(picture)
	var label := Label.new()
	label.text = str(bin.get("label", ""))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", UiKit.COLOR_TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(label)
	ListenGate.attach(button, str(bin.get("ask", bin.get("label", ""))), NarrationScript.bin_id(str(_activity.id), str(bin.id)), _on_bin.bind(str(bin.id), button), true)
	return button


func _style_bin(button: Button, glowing: bool) -> void:
	var border := Color("#FDC90A") if glowing else UiKit.COLOR_PRIMARY
	var fill := Color("#FFF6CC") if glowing else Color.WHITE
	button.add_theme_stylebox_override("normal", _box(fill, border, 10 if glowing else 4))
	button.add_theme_stylebox_override("hover", _box(Color("#F1ECFA"), UiKit.COLOR_PRIMARY, 4))
	button.add_theme_stylebox_override("pressed", _box(Color("#E2D9F4"), UiKit.COLOR_PRIMARY, 4))
	button.add_theme_stylebox_override("disabled", _box(Color("#EEEAE0"), Color("#C9C0AE"), 3))


func _box(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(26)
	box.set_content_margin_all(8)
	return box


func _ready() -> void:
	var store := get_node_or_null("/root/SaveStore")
	_slot.character.gaze_target = null
	_slot.tapped.connect(func() -> void:  # tapping Yukti repeats what she said
		var narrator := get_node_or_null("/root/Narrator")
		if narrator != null:
			narrator.replay())
	if store != null and store.get("reduced_motion") == true:
		_picture.set_meta("still", true)
	if _items.is_empty() or _bins.is_empty():
		_say("Yukti can't find the things to sort for this game.")
		return
	_ask()


# ------------------------------------------------------------------ the rounds

func _ask() -> void:
	_locked = false
	_tries = 0
	var item: Dictionary = _items[_index]
	_correct_bin = str(item.bin)
	for id in _bin_buttons:
		var button: Button = _bin_buttons[id]
		button.disabled = false
		button.modulate = Color.WHITE
		_style_bin(button, false)
	_picture.show_item(str(item.id))
	_picture.scale = Vector2.ONE
	_picture.modulate = Color.WHITE
	_picture.pivot_offset = _picture.size / 2.0
	_caption.text = str(item.label)
	var label := str(item.label)
	var ask_line := _line("sort_ask", "Which bin does it go in?")
	var spoken: Array = [{"text": label, "id": NarrationScript.item_id(_activity.id, item.id)}]
	var bubble_text := "%s. %s" % [label, ask_line]
	if _index == 0 and str(_activity.get("ask_first", "")) != "":
		spoken.push_front({"text": str(_activity.ask_first), "id": NarrationScript.activity_id(_activity.id, "ask_first")})
		bubble_text = str(_activity.ask_first)
	else:
		spoken.append({"text": ask_line, "id": NarrationScript.line_id("sort_ask")})
	_say_all(bubble_text, spoken)
	_slot.character.show_mood("curious")
	_look_at_stage()


func _on_bin(bin_id: String, button: Button) -> void:
	if _locked:
		return
	if bin_id == _correct_bin:
		_correct(button)
	else:
		_wrong(button)


func _correct(button: Button) -> void:
	_locked = true
	for id in _bin_buttons:
		(_bin_buttons[id] as Button).disabled = true
	button.modulate = Color("#CFF5D0")
	progress_dots.set_filled(_index + 1)
	var item: Dictionary = _items[_index]
	_say(str(item.get("say", "")), NarrationScript.item_say_id(_activity.id, item.id))
	_slot.character.show_mood("explaining" if _index % 2 == 0 else "cheering")
	_slot.character.hop()
	_drop_item()
	await _pause(show_seconds)
	await _wait_for_narration(6.0)  # never cut her off mid-sentence
	if not is_inside_tree():
		return
	_index += 1
	if _index >= _items.size():
		_finish()
	else:
		_ask()


## The thing shrinks into the bin (a still fade when motion is reduced).
func _drop_item() -> void:
	var tween := create_tween()
	if _picture.has_meta("still"):
		tween.tween_property(_picture, "modulate:a", 0.0, 0.3)
	else:
		tween.set_parallel(true)
		tween.tween_property(_picture, "scale", Vector2(0.25, 0.25), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_property(_picture, "modulate:a", 0.0, 0.6)


func _wrong(button: Button) -> void:
	_tries += 1
	button.disabled = true
	_say(_line("sequence_oops", "Hmm, try another one!"), NarrationScript.line_id("sequence_oops"))
	_slot.character.show_mood("oops")
	if _tries >= 2 and _bin_buttons.has(_correct_bin):
		# After two tries, point at the right bin. No penalty, no counting.
		_style_bin(_bin_buttons[_correct_bin], true)
		_say(_line("sequence_hint", "Try the glowing one!"), NarrationScript.line_id("sequence_hint"))
	await _pause(1.4)
	if is_inside_tree() and not _locked:
		_slot.character.show_mood("curious")


# ---------------------------------------------------------------- the ending

func _finish() -> void:
	progress_dots.set_filled(_items.size())
	SaveStore.complete_activity(str(_activity.id), 1)
	_bin_row.visible = false
	_picture.show_item("")
	_caption.text = ""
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
	_bottom.add_child(panel)
	_slot.character.gaze_target = null


# -------------------------------------------------------------------- helpers

func _say(text: String, narration_id: String = "") -> void:
	_bubble.visible = text != ""
	_bubble.set_text(text)
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null and text != "":
		narrator.speak(text, narration_id)


## Show `bubble_text` and read several lines in a row.
func _say_all(bubble_text: String, spoken: Array) -> void:
	_bubble.visible = bubble_text != ""
	_bubble.set_text(bubble_text)
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null:
		narrator.speak_all(spoken)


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


func _look_at_stage() -> void:
	_slot.character.gaze_target = _picture.get_global_rect().get_center()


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
