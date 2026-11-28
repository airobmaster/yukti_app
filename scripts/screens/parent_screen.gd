extends ScreenBase

var _motion_button: Button
var _aloud_button: Button
var _voice_button: Button
var _pitch_button: Button
var _voice_label: Label


func _build() -> void:
	add_header("For grown-ups")
	var column := add_scroll_column()

	# Settings first, so they are easy to find without scrolling.
	_aloud_button = make_button("", _toggle_aloud, Vector2(480, 96))
	_aloud_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_aloud_button)
	column.add_child(_label("Read aloud: Yukti says her words out loud, so children who cannot read yet can play. Turn it off for children who read, or for quiet places. The words always stay on screen.", 26))

	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null and narrator.voice_count() > 0:
		_voice_button = make_button("", _change_voice, Vector2(480, 96))
		_voice_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		column.add_child(_voice_button)
		_pitch_button = make_button("", _change_pitch, Vector2(480, 96))
		_pitch_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		column.add_child(_pitch_button)
		column.add_child(_label("No phone or computer has a real child's voice. Tap the Voice and Pitch buttons: each plays a sample, so you can choose what sounds friendliest. A higher pitch sounds younger.", 24))
	_voice_label = _label(_voice_text(), 22)
	column.add_child(_voice_label)

	_motion_button = make_button("", _toggle_motion, Vector2(480, 96))
	_motion_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_motion_button)
	column.add_child(_label("Reduce motion stops Yukti's blinking, waving, bouncing and fidgeting, and keeps her eyes still. It takes effect the next time a screen opens.", 26))
	_refresh_buttons()

	if ContentStore.parent_sections.is_empty():
		column.add_child(_label("Information for grown-ups is not available right now.", UiKit.FONT_BODY))
	for section in ContentStore.parent_sections:
		column.add_child(_label(section.heading, UiKit.FONT_HEADING))
		column.add_child(_label(section.body, UiKit.FONT_BODY))


func _toggle_aloud() -> void:
	SaveStore.set_read_aloud(not SaveStore.read_aloud)
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null:
		if SaveStore.read_aloud:
			narrator.speak(narrator.SAMPLE_TEXT, "")  # a quick check that the voice works
		else:
			narrator.stop()
	_refresh_buttons()


func _change_voice() -> void:
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null:
		narrator.cycle_voice()
	_refresh_buttons()


func _change_pitch() -> void:
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null:
		narrator.cycle_pitch()
	_refresh_buttons()


func _toggle_motion() -> void:
	SaveStore.set_reduced_motion(not SaveStore.reduced_motion)
	_refresh_buttons()


func _refresh_buttons() -> void:
	_aloud_button.text = "Read aloud: %s" % ("On" if SaveStore.read_aloud else "Off")
	_motion_button.text = "Reduce motion: %s" % ("On" if SaveStore.reduced_motion else "Off")
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null and _voice_button != null:
		_voice_button.text = "Voice: %s" % narrator.voice_name.replace("Microsoft ", "")
		_pitch_button.text = "Pitch: %s" % narrator.pitch_label()
	if _voice_label != null:
		_voice_label.text = _voice_text()


## Says which voice will be used, or that none was found on this device.
func _voice_text() -> String:
	var narrator := get_node_or_null("/root/Narrator")
	if narrator == null or not narrator.is_available():
		return "No voice was found on this device, so Yukti will stay quiet and show her words only."
	if narrator.voice_name != "":
		return "Voice on this device: %s (%d to choose from)." % [narrator.voice_name, narrator.voice_count()]
	return "Yukti is using recorded voices."


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
