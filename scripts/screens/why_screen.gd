extends ScreenBase
## "Ask Yukti Why?": its own place, opened from Home once a game is finished.
## Three steps, each on its own, so nothing else can be read meanwhile:
##   1. TASKS: only the names of games the child has finished.
##   2. QUESTIONS: only that game's questions (hover or first tap reads one;
##      the next tap asks it).
##   3. ANSWER: the full question, then its answer, with everything else hidden.
## "All questions" stops Yukti and returns to step 2; the arrows open the
## previous or next question of the same game.

var _activities: Array = []        # finished games that have questions
var _slot: CharacterSlot
var _bubble: SpeechBubble
var _tasks_view: VBoxContainer
var _tasks_grid: GridContainer
var _list_view: VBoxContainer
var _grid: GridContainer
var _selected: String = ""         # game whose questions are shown
var _answer_view: VBoxContainer
var _answer_scroll: ScrollContainer
var _answer_question: Label
var _answer_text: Label
var _answer_try: Label
var _try_button: Button
var _stars: ProgressDots
var _current_activity: String = ""
var _answer_open: bool = false
var _shown: Array = []             # the questions of the open game, in order
var _shown_index: int = 0
var _prev_button: Button
var _next_button: Button


func _build() -> void:
	_activities = WhyUnlocks.unlocked_activities()
	var wanted := str(SceneNav.params.get("activity_id", ""))

	var header := add_header("Ask Yukti Why?")
	(header.get_child(1) as Label).add_theme_font_size_override("font_size", 48)

	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 28)
	body.add_child(main)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 16)
	main.add_child(left)
	_build_tasks_view(left)
	_build_list_view(left)
	_build_answer_view(left)

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(340, 0)
	right.add_theme_constant_override("separation", 8)
	main.add_child(right)
	_bubble = SpeechBubble.new("", 320.0, SpeechBubble.Tail.DOWN_LEFT)
	_bubble.font_size = 28
	_bubble.set_tappable(true)
	_bubble.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	right.add_child(_bubble)
	_slot = CharacterSlot.new()
	_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot.custom_minimum_size = Vector2(0, 140)
	right.add_child(_slot)
	_slot.tapped.connect(func() -> void:
		var narrator := get_node_or_null("/root/Narrator")
		if narrator != null:
			narrator.replay())

	if wanted != "" and WhyUnlocks.is_unlocked(wanted):
		_show_questions(wanted)  # arriving from the end of a game
	else:
		_show_tasks()
	_greet.call_deferred()


# ------------------------------------------------------------------ step 1: tasks

func _build_tasks_view(parent: Control) -> void:
	_tasks_view = VBoxContainer.new()
	_tasks_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(_tasks_view)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tasks_view.add_child(scroll)
	_tasks_grid = GridContainer.new()
	_tasks_grid.columns = 2
	_tasks_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tasks_grid.add_theme_constant_override("h_separation", 16)
	_tasks_grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(_tasks_grid)
	# Only finished games are listed; the others stay hidden until they are played.
	for activity in _activities:
		var id := str(activity.id)
		var button: Button = GlyphButton.new("topic:" + _topic_of(id), 72.0)
		button.text = str(activity.title)
		button.custom_minimum_size = Vector2(0, 130)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size", 30)
		ListenGate.attach(button, str(activity.title), NarrationScript.activity_id(id, "title"), _show_questions.bind(id), true)
		_tasks_grid.add_child(button)


## A picture for the game: the topic of its first question.
func _topic_of(activity_id: String) -> String:
	var questions := ContentStore.questions_for_activity(activity_id)
	return str(questions[0].get("topic", "")) if not questions.is_empty() else ""


func _show_tasks() -> void:
	_answer_open = false
	_answer_view.visible = false
	_list_view.visible = false
	_tasks_view.visible = true
	_selected = ""


# --------------------------------------------------------------- step 2: questions

func _build_list_view(parent: Control) -> void:
	_list_view = VBoxContainer.new()
	_list_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_view.add_theme_constant_override("separation", 16)
	parent.add_child(_list_view)
	var games := make_button("All games", _show_tasks_and_say, Vector2(260, 72), "back", "all_games")
	games.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	games.add_theme_font_size_override("font_size", 24)
	_list_view.add_child(games)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_view.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(_grid)


func _show_questions(activity_id: String) -> void:
	_selected = activity_id
	_answer_open = false
	_answer_view.visible = false
	_tasks_view.visible = false
	_list_view.visible = true
	for child in _grid.get_children():
		child.queue_free()
	for q in ContentStore.questions_for_activity(activity_id):
		var button: Button = GlyphButton.new("topic:" + str(q.get("topic", "")), 60.0)
		button.text = str(q.question)
		button.custom_minimum_size = Vector2(0, 110)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size", 26)
		# Hover (mouse) or first tap (touch) reads the question; the next tap asks it.
		ListenGate.attach(button, str(q.question), NarrationScript.question_id(str(q.id)), _ask.bind(q), true)
		_grid.add_child(button)
	if is_inside_tree() and _bubble != null:
		_say(ContentStore.line("why_pick"), NarrationScript.line_id("why_pick"))


func _show_tasks_and_say() -> void:
	_show_tasks()
	_greet()


func _greet() -> void:
	if _tasks_view.visible:
		if _activities.is_empty():
			_say(ContentStore.line("why_locked"), NarrationScript.line_id("why_locked"))
		else:
			_say(ContentStore.line("why_pick_task"), NarrationScript.line_id("why_pick_task"))
	else:
		_say(ContentStore.line("why_pick"), NarrationScript.line_id("why_pick"))


# ---------------------------------------------------------------- answer view

func _build_answer_view(parent: Control) -> void:
	_answer_view = VBoxContainer.new()
	_answer_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_answer_view.add_theme_constant_override("separation", 14)
	_answer_view.visible = false
	parent.add_child(_answer_view)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	_answer_view.add_child(nav)
	_prev_button = make_button("Previous", _step.bind(-1), Vector2(210, 72), "back", "previous_question")
	_prev_button.add_theme_font_size_override("font_size", 24)
	nav.add_child(_prev_button)
	var all := make_button("All questions", _on_all, Vector2(0, 72), "list", "all_questions")
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.add_theme_font_size_override("font_size", 24)
	nav.add_child(all)
	_next_button = make_button("Next", _step.bind(1), Vector2(190, 72), "next", "next_question")
	_next_button.add_theme_font_size_override("font_size", 24)
	nav.add_child(_next_button)

	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(32)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	_answer_view.add_child(panel)
	# Long answers scroll inside the card so the buttons below are always on screen.
	_answer_scroll = ScrollContainer.new()
	_answer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_answer_scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	_answer_scroll.add_child(box)
	_answer_question = _label(30, UiKit.COLOR_PRIMARY)
	_answer_text = _label(40, UiKit.COLOR_TEXT)
	_answer_try = _label(30, UiKit.COLOR_TEXT)
	box.add_child(_answer_question)
	box.add_child(_answer_text)
	box.add_child(_answer_try)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_answer_view.add_child(row)
	_stars = ProgressDots.new(3, "star")
	row.add_child(_stars)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_try_button = make_button("Try it for real!", _on_try_it, Vector2(285, 84), "star", "try_it")
	_try_button.add_theme_font_size_override("font_size", 24)
	row.add_child(_try_button)


func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## Opens one answer on its own page. The list is hidden (and its buttons can no
## longer be hovered), and anything Yukti was saying is cut off first, so only
## this question and its answer are read.
func _ask(question: Dictionary) -> void:
	var narrator := get_node_or_null("/root/Narrator")
	var answer := ContentStore.answer_for(question)
	var real_life := str(answer.get("real_life", ""))
	_current_activity = _selected
	_shown = ContentStore.questions_for_activity(_current_activity)
	_shown_index = 0
	for i in _shown.size():
		if _shown[i].id == question.get("id", ""):
			_shown_index = i
	_prev_button.disabled = _shown_index <= 0
	_next_button.disabled = _shown_index >= _shown.size() - 1
	_answer_question.text = str(question.get("question", ""))
	_answer_text.text = str(answer.get("short_answer", "I don't know yet. Let's find out together!"))
	_answer_try.text = "Try it: %s" % real_life if real_life != "" else ""
	_answer_try.visible = real_life != ""
	_answer_scroll.scroll_vertical = 0
	_list_view.visible = false
	_tasks_view.visible = false
	_answer_view.visible = true
	_answer_open = true
	_bubble.visible = false
	var activity := ContentStore.get_activity(_current_activity)
	_try_button.visible = str(activity.get("try_it_line", "")) != ""
	_try_button.disabled = SaveStore.stars_for(_current_activity) >= 3
	SaveStore.complete_activity(_current_activity, 2)
	_stars.set_filled(maxi(SaveStore.stars_for(_current_activity), 2))
	if narrator != null:
		narrator.stop()  # whatever the child half-heard on the list is cut off
		var id := str(question.get("id", ""))
		# Always the WHOLE question first (the child may have heard only part of it), then the answer.
		var spoken: Array = []
		spoken.append({"text": str(question.get("question", "")), "id": NarrationScript.question_id(id)})
		spoken.append({"text": str(answer.get("short_answer", "")), "id": NarrationScript.answer_id(id)})
		if real_life != "":
			spoken.append({"text": real_life, "id": NarrationScript.real_life_id(id)})
		narrator.speak_all(spoken)
	_slot.character.show_mood("explaining")
	_slot.character.hop()


func _on_try_it() -> void:
	SaveStore.complete_activity(_current_activity, 3)
	_stars.set_filled(3)
	_try_button.disabled = true
	var activity := ContentStore.get_activity(_current_activity)
	_bubble.visible = true
	_say(str(activity.get("try_it_line", "")), NarrationScript.activity_id(_current_activity, "try_it_line"))
	_slot.character.show_mood("cheering")
	_slot.character.hop()


## The arrows: the previous (-1) or next (+1) question of this game.
func _step(direction: int) -> void:
	var target := _shown_index + direction
	if target >= 0 and target < _shown.size():
		_ask(_shown[target])


func _on_all() -> void:
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null:
		narrator.stop()
	_bubble.visible = true
	_show_questions(_current_activity)
	_slot.character.show_mood("curious")


func _say(text: String, narration_id: String = "") -> void:
	_bubble.visible = text != ""
	_bubble.set_text(text)
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null and text != "":
		narrator.speak(text, narration_id)


func is_answer_open() -> bool:
	return _answer_open
