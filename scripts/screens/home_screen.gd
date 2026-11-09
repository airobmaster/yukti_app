extends ScreenBase
## Yukti's home: an illustrated room. Tapping an object opens its activity;
## tapping Yukti makes her giggle.

const CHARACTER_RECT := Rect2(485, 195, 330, 450)
const BUBBLE_RIGHT_EDGE := 535.0
const BUBBLE_TOP := 170.0

var _stage: HomeStage
var _bubble: SpeechBubble


func _standard_layout() -> bool:
	return false


func _build() -> void:
	_stage = HomeStage.new()
	_stage.custom_minimum_size = HomeStage.SIZE
	_stage.size = HomeStage.SIZE
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var done := {}
	for id in SaveStore.completed_ids():
		done[id] = true
	_stage.completed = done
	add_child(_stage)

	_add_hotspots()

	var slot := CharacterSlot.new()
	slot.position = CHARACTER_RECT.position
	slot.size = CHARACTER_RECT.size
	slot.character.show_mood("greeting")
	_stage.add_child(slot)

	var greeting := ContentStore.line("home_greeting")
	if greeting != "":
		_bubble = SpeechBubble.new(greeting, 330.0, SpeechBubble.Tail.RIGHT)
		_stage.add_child(_bubble)
		_bubble.resized.connect(_place_bubble)
		_place_bubble.call_deferred()

	_add_overlay()
	_layout_stage()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_stage()


func _layout_stage() -> void:
	if _stage != null:
		_stage.position = ((size - HomeStage.SIZE) / 2.0).round()


func _draw() -> void:
	HomeStage.draw_backdrop(self, size)


func _place_bubble() -> void:
	if _bubble != null:
		_bubble.position = Vector2(BUBBLE_RIGHT_EDGE - _bubble.size.x, BUBBLE_TOP)


func _add_hotspots() -> void:
	for spot in HomeStage.HOTSPOTS:
		var activity := ContentStore.get_activity(spot.id)
		if activity.is_empty():
			continue  # not published (e.g. still a draft in a release build)
		var rect: Rect2 = spot.rect
		var button := Button.new()
		button.position = rect.position
		button.size = rect.size
		button.custom_minimum_size = rect.size
		button.flat = true
		# No hover caption: the object already shows its name. Screen readers still get it.
		button.accessibility_name = activity.title
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(1, 1, 1, 0.28)
		hover.set_corner_radius_all(24)
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
		button.pressed.connect(_open_activity.bind(spot.id))
		_stage.add_child(button)
		_add_label(activity.title, rect)


## A readable name under each object (for parents and early readers).
func _add_label(text: String, rect: Rect2) -> void:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.92)
	style.set_corner_radius_all(22)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", UiKit.COLOR_TEXT)
	pill.add_child(label)
	_stage.add_child(pill)
	pill.reset_size()
	pill.position = Vector2(rect.get_center().x - pill.size.x / 2.0, minf(rect.end.y + 6.0, HomeStage.SIZE.y - pill.size.y - 6.0))


## Back, stars and Journal stay in the screen corners (not the stage).
func _add_overlay() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, SCREEN_MARGIN)
	add_child(margin)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 24)
	column.add_child(row)
	row.add_child(make_button("Back", SceneNav.go_back, Vector2(200, 96)))
	var note := Label.new()
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 22)
	if ContentStore.include_drafts:
		note.text = "Development build: draft content is visible."
	row.add_child(note)
	var stars := Label.new()
	stars.text = "Stars: %d" % SaveStore.total_stars()
	stars.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(stars)
	row.add_child(make_button("My Journal", func() -> void: SceneNav.go("journal")))



func _open_activity(activity_id: String) -> void:
	SceneNav.go("activity", {"activity_id": activity_id})
