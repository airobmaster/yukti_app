extends ScreenBase
## Developer-only: try every expression and pose. Reached from the Title
## screen in debug builds only.

var _slot: CharacterSlot
var _pose: String = "idle"
var _expression: String = "happy"


func _build() -> void:
	add_header("Character gallery (dev)")
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 32)
	body.add_child(row)

	_slot = CharacterSlot.new()
	_slot.custom_minimum_size = Vector2(420, 0)
	_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_slot)

	# The lists are taller than a phone screen, so they scroll.
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	scroll.add_child(column)
	column.add_child(_heading("Expressions"))
	column.add_child(_button_grid(YuktiCharacter.EXPRESSIONS.keys(), _set_expression))
	column.add_child(_heading("Poses"))
	column.add_child(_button_grid(YuktiCharacter.POSES.keys(), _set_pose))
	column.add_child(_heading("Moods (pose + expression, use these in game)"))
	column.add_child(_button_grid(YuktiCharacter.MOODS.keys(), _set_mood))
	column.add_child(_heading("Fidgets (while idle or hips)"))
	column.add_child(_button_grid(YuktiCharacter.IDLE_KINDS, _play_idle))
	var motion := CheckButton.new()
	motion.text = "Animated"
	motion.button_pressed = true
	motion.toggled.connect(func(on: bool) -> void: _slot.character.animated = on)
	column.add_child(motion)


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 32)
	return label


func _button_grid(names: Array, on_press: Callable) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for item_name in names:
		var button := make_button(str(item_name), on_press.bind(str(item_name)), Vector2(160, 64))
		button.add_theme_font_size_override("font_size", 22)
		grid.add_child(button)
	return grid


func _set_expression(expression_name: String) -> void:
	_slot.character.set_expression(expression_name)


func _set_mood(mood_name: String) -> void:
	_slot.character.show_mood(mood_name)


func _play_idle(kind: String) -> void:
	_slot.character.play_idle(kind)


func _set_pose(pose_name: String) -> void:
	_slot.character.set_pose(pose_name)
