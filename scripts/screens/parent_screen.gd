extends ScreenBase

var _motion_button: Button


func _build() -> void:
	add_header("For grown-ups")
	var column := add_scroll_column()

	# Settings first, so they are easy to find without scrolling.
	_motion_button = make_button("", _toggle_motion, Vector2(420, 96))
	_motion_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_motion_button)
	column.add_child(_label("Reduce motion stops Yukti's blinking, waving, bouncing and fidgeting, and keeps her eyes still. It takes effect the next time a screen opens.", 26))
	_refresh_motion_button()

	if ContentStore.parent_sections.is_empty():
		column.add_child(_label("Information for grown-ups is not available right now.", UiKit.FONT_BODY))
	for section in ContentStore.parent_sections:
		column.add_child(_label(section.heading, UiKit.FONT_HEADING))
		column.add_child(_label(section.body, UiKit.FONT_BODY))


func _toggle_motion() -> void:
	SaveStore.set_reduced_motion(not SaveStore.reduced_motion)
	_refresh_motion_button()


func _refresh_motion_button() -> void:
	_motion_button.text = "Reduce motion: %s" % ("On" if SaveStore.reduced_motion else "Off")


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
