extends SceneTree
## Developer aid: renders every expression and pose to one PNG contact sheet.
## Run (needs a window):
##   godot --path . --resolution 1600x900 -s tools/character_sheet.gd -- <output.png>


func _initialize() -> void:
	var out_path := "user://character_sheet.png"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]

	var background := ColorRect.new()
	background.color = UiKit.COLOR_BG
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(box)
	box.theme = UiKit.make_theme()

	box.add_child(_row("Expressions", YuktiCharacter.EXPRESSIONS.keys(), "expression"))
	box.add_child(_row("Poses", YuktiCharacter.POSES.keys(), "pose"))
	box.add_child(_row("Moods (pose + expression)", YuktiCharacter.MOODS.keys(), "mood"))

	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(out_path)
	print("saved ", out_path)
	quit()


func _row(title: String, names: Array, kind: String) -> Control:
	var wrapper := VBoxContainer.new()
	wrapper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 28)
	wrapper.add_child(heading)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wrapper.add_child(row)
	for item_name in names:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var slot := CharacterSlot.new()
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.character.animated = false
		match kind:
			"expression":
				slot.character.show_state("hips", str(item_name))
			"pose":
				slot.character.show_state(str(item_name), "happy")
			_:
				slot.character.show_mood(str(item_name))
		cell.add_child(slot)
		var label := Label.new()
		label.text = str(item_name)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 22)
		cell.add_child(label)
		row.add_child(cell)
	return wrapper
