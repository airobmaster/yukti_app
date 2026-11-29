extends ScreenBase
## Opens an activity. "sequence" activities with steps play as a SequenceGame,
## "classify" activities with items as a ClassifyGame, "choice" activities with
## colours and items as a PlateGame, "drag_drop" activities with items as a TidyGame; the others are still placeholders until their milestone.

var _activity: Dictionary = {}
var _status_label: Label
var _replay_button: Button
var _slot: CharacterSlot
var _bubble: SpeechBubble


func _build() -> void:
	_activity = ContentStore.get_activity(str(SceneNav.params.get("activity_id", "")))
	if _activity.is_empty():
		add_header("Oops")
		add_text("Yukti can't find that game. Let's go back and pick another one!")
		return
	if str(_activity.get("mechanic", "")) == "sequence" and not (_activity.get("steps", []) as Array).is_empty():
		_build_sequence()
	elif str(_activity.get("mechanic", "")) == "classify" and not (_activity.get("items", []) as Array).is_empty():
		_build_classify()
	elif str(_activity.get("mechanic", "")) == "drag_drop" and not (_activity.get("items", []) as Array).is_empty():
		_build_tidy()
	elif str(_activity.get("mechanic", "")) == "choice" and not (_activity.get("items", []) as Array).is_empty():
		_build_plate()
	else:
		_build_placeholder()


func _build_sequence() -> void:
	var row := add_header(_activity.title)
	# A long title must not push the progress dots and the "i" off a phone screen.
	(row.get_child(1) as Label).add_theme_font_size_override("font_size", 44)
	row.add_theme_constant_override("separation", 24)
	var sources := ContentStore.sources_for(_activity)
	var game := SequenceGame.new(_activity, sources)
	game.replay_requested.connect(replay)
	row.add_child(game.progress_dots)
	if not sources.is_empty():
		row.add_child(game.info_button)
	body.add_child(game)


func _build_classify() -> void:
	var row := add_header(_activity.title)
	(row.get_child(1) as Label).add_theme_font_size_override("font_size", 44)
	row.add_theme_constant_override("separation", 24)
	var sources := ContentStore.sources_for(_activity)
	var game := ClassifyGame.new(_activity, sources)
	game.replay_requested.connect(replay)
	row.add_child(game.progress_dots)
	if not sources.is_empty():
		row.add_child(game.info_button)
	body.add_child(game)


func _build_plate() -> void:
	var row := add_header(_activity.title)
	(row.get_child(1) as Label).add_theme_font_size_override("font_size", 44)
	row.add_theme_constant_override("separation", 24)
	var sources := ContentStore.sources_for(_activity)
	var game := PlateGame.new(_activity, sources)
	game.replay_requested.connect(replay)
	row.add_child(game.progress_dots)
	if not sources.is_empty():
		row.add_child(game.info_button)
	body.add_child(game)


func _build_tidy() -> void:
	var row := add_header(_activity.title)
	(row.get_child(1) as Label).add_theme_font_size_override("font_size", 44)
	row.add_theme_constant_override("separation", 24)
	var sources := ContentStore.sources_for(_activity)
	var game := TidyGame.new(_activity, sources)
	game.replay_requested.connect(replay)
	row.add_child(game.progress_dots)
	if not sources.is_empty():
		row.add_child(game.info_button)
	body.add_child(game)


func _build_placeholder() -> void:
	add_header(_activity.title)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 32)
	body.add_child(row)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 24)
	row.add_child(left)

	_bubble = SpeechBubble.new(str(_activity.get("instructions", "")), 640.0, SpeechBubble.Tail.RIGHT)
	_bubble.set_tappable(true)
	_bubble.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(_bubble)
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null and str(_activity.get("instructions", "")) != "":
		narrator.speak(str(_activity.instructions), NarrationScript.activity_id(_activity.id, "instructions"))

	var note := Label.new()
	note.text = "Placeholder: the real '%s' game is coming in a later milestone." % _activity.mechanic
	note.add_theme_font_size_override("font_size", 26)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(note)

	var questions := ContentStore.questions_for_activity(_activity.id)
	if not questions.is_empty():
		var linked := Label.new()
		linked.text = "Ask Yukti Why? (%d linked question%s)" % [questions.size(), "" if questions.size() == 1 else "s"]
		linked.add_theme_font_size_override("font_size", 26)
		left.add_child(linked)

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(fill)
	_status_label = Label.new()
	_status_label.text = _progress_text()
	left.add_child(_status_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 20)
	left.add_child(buttons)
	var finish := make_button("I did it! (test)", _on_finish)
	buttons.add_child(finish)
	_replay_button = make_button("Play again", replay, UiKit.MIN_BUTTON, "replay", "play_again")
	_replay_button.visible = SaveStore.is_completed(_activity.id)
	buttons.add_child(_replay_button)

	_slot = CharacterSlot.new()
	_slot.custom_minimum_size = Vector2(360, 0)
	_slot.character.show_mood("explaining")
	row.add_child(_slot)


## "Play again" for every activity: start the same activity afresh. Stars are
## never reset (the best is kept), so replaying costs nothing and earns nothing extra.
func replay() -> void:
	SceneNav.go("activity", {"activity_id": str(_activity.get("id", ""))})


func _on_finish() -> void:
	var saved := SaveStore.complete_activity(_activity.id, 1)
	_status_label.text = _progress_text() if saved else "Hmm, Yukti couldn't remember that. Let's try again!"
	if saved:
		_replay_button.visible = true
		_slot.character.show_mood("done")
		_slot.character.hop()
		var line := ContentStore.line("activity_done")
		if line != "":
			_bubble.set_text(line)


func _progress_text() -> String:
	return "Star collected!" if SaveStore.is_completed(_activity.id) else "Ready when you are."
