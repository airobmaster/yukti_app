class_name TidyGame
extends Control
## "Clean Your Room": six things lie around the room and the child puts each
## one where it belongs (toy box, book shelf, wash basket). Two ways to play,
## so it works on a touchscreen, with a mouse, or with a shaky hand:
##   - DRAG a thing onto its place, or
##   - TAP the thing, then TAP the place (a first tap on a place says where it
##     is; the second tap puts the thing there, as with the other games).
## A wrong place is never punished: the thing slides back with a kind word, and
## after two tries the right place glows. The room empties as things are put away.
##
## Driven by the activity data ("bins" are the places, "items" the things).

## Emitted when the child taps "Play again"; the activity screen restarts the game.
signal replay_requested

const SHOW_SECONDS := 2.0
const FINISH_SECONDS := 2.2
const DRAG_START := 12.0     # pixels before a press becomes a drag (otherwise it is a tap)
const DROP_SLACK := 24.0     # how far outside a place a drop still counts
const THING_SIZE := Vector2(130, 130)
## Where things lie in the room, as fractions of the free space.
const SPOTS := [Vector2(0.02, 0.02), Vector2(0.4, 0.0), Vector2(0.78, 0.04), Vector2(0.1, 0.9), Vector2(0.5, 0.88), Vector2(0.92, 0.86)]


## One thing lying in the room. Reads its name when hovered, can be dragged or
## tapped. Does not use the Button's own click, so a drag never counts as a tap.
class Thing extends Button:
	signal tapped(thing: Thing)
	signal dropped(thing: Thing, at: Vector2)

	var data: Dictionary = {}
	var home: Vector2 = Vector2.ZERO
	var placed: bool = false

	var _down: bool = false
	var _dragging: bool = false
	var _press_at: Vector2 = Vector2.ZERO
	var _grab: Vector2 = Vector2.ZERO

	func _init(thing: Dictionary) -> void:
		data = thing
		flat = true
		button_mask = 0  # mouse handling is done below; the keyboard still "presses"
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = TidyGame.THING_SIZE
		size = TidyGame.THING_SIZE
		accessibility_name = str(thing.get("label", ""))
		for state in ["normal", "hover", "pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		var picture := RoomPictures.ThingPicture.new(str(thing.get("id", "")))
		picture.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(picture)
		pressed.connect(func() -> void: tapped.emit(self))  # Enter or Space

	func is_dragging() -> bool:
		return _dragging

	func mark(selected: bool) -> void:
		pivot_offset = size / 2.0
		scale = Vector2(1.15, 1.15) if selected else Vector2.ONE
		modulate = Color(1.0, 0.95, 0.7) if selected else Color.WHITE

	func _gui_input(event: InputEvent) -> void:
		if placed:
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_down = true
				_dragging = false
				_press_at = event.global_position
				_grab = event.global_position - global_position
			elif _down:
				_down = false
				if _dragging:
					_dragging = false
					z_index = 0
					dropped.emit(self, event.global_position)
				else:
					tapped.emit(self)
		elif event is InputEventMouseMotion and _down:
			if not _dragging and (event.global_position - _press_at).length() > TidyGame.DRAG_START:
				_dragging = true
				z_index = 20
				pivot_offset = size / 2.0
				scale = Vector2(1.1, 1.1)
			if _dragging:
				global_position = event.global_position - _grab


## Pauses, in seconds. Variables so tests can run the whole game quickly.
var show_seconds: float = SHOW_SECONDS
var finish_delay: float = FINISH_SECONDS

var progress_dots: ProgressDots
var info_button: InfoButton

var _activity: Dictionary
var _places: Array
var _things: Array
var _sources: Array
var _yard: Control
var _slot: CharacterSlot
var _bubble: SpeechBubble
var _place_row: HBoxContainer
var _place_buttons: Dictionary = {}  # place id -> Button
var _bottom: VBoxContainer
var _end_panel: Control
var _selected: Thing
var _tries: Dictionary = {}          # thing id -> wrong tries
var _placed_count: int = 0
var _finishing: bool = false         # set once the last thing is away; nothing else is accepted
var _spots: Array = []


func _init(activity: Dictionary, sources: Array) -> void:
	_activity = activity
	_places = activity.get("bins", [])
	_things = activity.get("items", [])
	_sources = sources
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	progress_dots = ProgressDots.new(_things.size())
	info_button = InfoButton.new()
	info_button.opened.connect(_show_sources)

	# Safety net: a small screen scrolls instead of anything falling off the bottom.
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
	middle.add_child(_build_room())
	middle.add_child(_build_yukti_column())

	_bottom = VBoxContainer.new()
	root.add_child(_bottom)
	_place_row = HBoxContainer.new()
	_place_row.add_theme_constant_override("separation", 20)
	_bottom.add_child(_place_row)
	for place in _places:
		var button := _make_place(place)
		_place_buttons[str(place.id)] = button
		_place_row.add_child(button)


func _build_room() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#FFEBC8")
	style.set_corner_radius_all(32)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	# The things lie anywhere in this free-form area (no container moves them).
	_yard = Control.new()
	_yard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_yard.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_yard.custom_minimum_size = Vector2(300, 220)
	_yard.resized.connect(_lay_out_things)
	panel.add_child(_yard)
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


func _make_place(place: Dictionary) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 150)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.accessibility_name = str(place.get("label", ""))
	_style_place(button, false)
	var inner := VBoxContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 0)
	button.add_child(inner)
	var picture := RoomPictures.PlacePicture.new(str(place.id))
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(picture)
	var label := Label.new()
	label.text = str(place.get("label", ""))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", UiKit.COLOR_TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(label)
	# Hover or first tap says "Does it go in the toy box?"; the next tap puts the picked thing there.
	ListenGate.attach(button, str(place.get("ask", place.get("label", ""))), NarrationScript.bin_id(str(_activity.id), str(place.id)), _on_place_tapped.bind(str(place.id)), true)
	return button


func _style_place(button: Button, glowing: bool) -> void:
	button.add_theme_stylebox_override("normal", _box(Color("#FFF6CC") if glowing else Color.WHITE, Color("#FDC90A") if glowing else UiKit.COLOR_PRIMARY, 10 if glowing else 4))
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
	_slot.character.gaze_target = null
	_slot.tapped.connect(func() -> void:  # tapping Yukti repeats what she said
		var narrator := get_node_or_null("/root/Narrator")
		if narrator != null:
			narrator.replay())
	if _things.is_empty() or _places.is_empty():
		_say("Yukti can't find the things to tidy for this game.")
		return
	_spots = SPOTS.duplicate()
	_spots.shuffle()
	var shuffled: Array = _things.duplicate()
	shuffled.shuffle()
	for i in shuffled.size():
		var thing := Thing.new(shuffled[i])
		thing.home = _spots[i % _spots.size()]
		thing.tapped.connect(_on_thing_tapped)
		thing.dropped.connect(_on_thing_dropped)
		ListenGate.attach(thing, str(shuffled[i].get("label", "")), NarrationScript.item_id(str(_activity.id), str(shuffled[i].id)), Callable(), false)
		_yard.add_child(thing)
	_lay_out_things()
	var first := str(_activity.get("ask_first", ""))
	_say(first, NarrationScript.activity_id(_activity.id, "ask_first"))
	_slot.character.show_mood("curious")


## Put each thing at its spot; called whenever the room changes size.
func _lay_out_things() -> void:
	if _yard == null:
		return
	var free := (_yard.size - THING_SIZE).max(Vector2.ZERO)
	for child in _yard.get_children():
		if child is Thing and not child.placed and not child.is_dragging():
			var thing: Thing = child
			thing.position = Vector2(thing.home.x * free.x, thing.home.y * free.y)  # home is a fraction of the free space


# ------------------------------------------------------------------ choosing

## A tap on a thing picks it up (Yukti says its name and asks where it goes).
func _on_thing_tapped(thing: Thing) -> void:
	if _finishing or thing.placed:
		return
	_select(thing)
	var ask := _line("tidy_ask", "Where does it go?")
	_say_all("%s. %s" % [thing.data.label, ask], [
		{"text": str(thing.data.label), "id": NarrationScript.item_id(str(_activity.id), str(thing.data.id))},
		{"text": ask, "id": NarrationScript.line_id("tidy_ask")}])


func _select(thing: Thing) -> void:
	if _selected != null and is_instance_valid(_selected):
		_selected.mark(false)
	_selected = thing
	if thing != null:
		thing.mark(true)


## A tap on a place puts the picked thing there.
func _on_place_tapped(place_id: String) -> void:
	if _finishing:
		return
	if _selected == null or not is_instance_valid(_selected) or _selected.placed:
		_say(_line("tidy_pick", "Pick something to tidy first!"), NarrationScript.line_id("tidy_pick"))
		return
	_try_place(_selected, place_id)


## A thing was let go at `at`: if that is over a place, try it there; otherwise it goes back.
func _on_thing_dropped(thing: Thing, at: Vector2) -> void:
	if _finishing:
		_send_home(thing)
		return
	for id in _place_buttons:
		var button: Button = _place_buttons[id]
		if button.get_global_rect().grow(DROP_SLACK).has_point(at):
			_try_place(thing, id)
			return
	_send_home(thing)


func _try_place(thing: Thing, place_id: String) -> void:
	if place_id == str(thing.data.bin):
		_correct(thing, place_id)
	else:
		_wrong(thing)


## Nothing is locked while Yukti talks: a child can pick up and drop the next
## thing at once (her new line simply replaces the old one).
func _correct(thing: Thing, place_id: String) -> void:
	thing.placed = true
	thing.mark(false)
	_selected = null
	_placed_count += 1
	progress_dots.set_filled(_placed_count)
	var button: Button = _place_buttons[place_id]
	_say(str(thing.data.get("say", "")), NarrationScript.item_say_id(_activity.id, thing.data.id))
	_slot.character.show_mood("explaining" if _placed_count % 2 == 1 else "cheering")
	_slot.character.hop()
	_put_away(thing, button)
	await _pause(show_seconds)
	await _wait_for_narration(6.0)  # never cut her off mid-sentence
	if not is_inside_tree():
		return
	if _placed_count >= _things.size() and not _finishing:
		_finishing = true
		_finish()


## The thing slides into the place and shrinks (a plain fade when motion is reduced).
func _put_away(thing: Thing, button: Button) -> void:
	var tween := create_tween()
	var store := get_node_or_null("/root/SaveStore")
	if store != null and store.get("reduced_motion") == true:
		tween.tween_property(thing, "modulate:a", 0.0, 0.3)
	else:
		var target := button.get_global_rect().get_center() - thing.size / 2.0
		tween.set_parallel(true)
		tween.tween_property(thing, "global_position", target, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(thing, "scale", Vector2(0.25, 0.25), 0.5)
		tween.tween_property(thing, "modulate:a", 0.0, 0.5).set_delay(0.2)
	tween.finished.connect(func() -> void:
		if is_instance_valid(thing):
			thing.visible = false)


func _wrong(thing: Thing) -> void:
	var tries := int(_tries.get(thing.data.id, 0)) + 1
	_tries[thing.data.id] = tries
	_send_home(thing)
	_say(_line("sequence_oops", "Hmm, try another one!"), NarrationScript.line_id("sequence_oops"))
	_slot.character.show_mood("oops")
	if tries >= 2:
		# After two tries, point at the right place. No penalty, no counting.
		_style_place(_place_buttons[str(thing.data.bin)], true)
		_say(_line("sequence_hint", "Try the glowing card!"), NarrationScript.line_id("sequence_hint"))
		get_tree().create_timer(4.0).timeout.connect(func() -> void:
			if is_instance_valid(self) and _place_buttons.has(str(thing.data.bin)):
				_style_place(_place_buttons[str(thing.data.bin)], false))


## A let-go or refused thing slides back to where it lay.
func _send_home(thing: Thing) -> void:
	if thing.placed:
		return
	thing.mark(false)
	if _selected == thing:
		_selected = null
	var free := (_yard.size - THING_SIZE).max(Vector2.ZERO)
	var spot: Vector2 = thing.home
	var target := _yard.global_position + Vector2(spot.x * free.x, spot.y * free.y)
	var tween := create_tween()
	tween.tween_property(thing, "global_position", target, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- the ending

func _finish() -> void:
	progress_dots.set_filled(_things.size())
	SaveStore.complete_activity(str(_activity.id), 1)
	_place_row.visible = false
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
