extends SceneTree
## Developer aid: one still frame of every handwashing animation on a PNG.
## Run (needs a window):
##   godot --path . --resolution 1800x1100 -s tools/animation_sheet.gd -- <output.png> [seconds]
## `seconds` picks which moment of the loop to draw (default 1.1).


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path := args[0] if args.size() > 0 else "user://animation_sheet.png"
	var at := float(args[1]) if args.size() > 1 else HandsAnimation.STILL_TIME

	var background := ColorRect.new()
	background.color = UiKit.COLOR_BG
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	root.add_child(grid)
	grid.theme = UiKit.make_theme()

	var anims: Array = []
	var kind := args[2] if args.size() > 2 else "hands"
	var ids: Array = TeethAnimation.STEP_IDS if kind == "teeth" else HandsAnimation.STEP_IDS
	for id in ids:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var panel := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color.WHITE
		style.set_corner_radius_all(20)
		panel.add_theme_stylebox_override("panel", style)
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var anim: StepAnimation = TeethAnimation.new() if kind == "teeth" else HandsAnimation.new()
		anim.size_flags_vertical = Control.SIZE_EXPAND_FILL
		anim.custom_minimum_size = Vector2(200, 150)
		anim.show_step(id)
		panel.add_child(anim)
		cell.add_child(panel)
		var label := Label.new()
		label.text = id
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 22)
		cell.add_child(label)
		grid.add_child(cell)
		anims.append(anim)
	for i in 3:
		await process_frame
	for anim in anims:
		anim.animated = true
		anim._t = at
		anim.set_process(false)  # hold this moment of the loop
		anim.queue_redraw()
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(out_path)
	print("saved ", out_path)
	quit()
