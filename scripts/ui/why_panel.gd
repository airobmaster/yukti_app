class_name WhyPanel
extends VBoxContainer
## "Ask Yukti Why?" after an activity: a few of the linked questions at a time,
## the real-life challenge, and the stars earned for curiosity. Predictable
## browsing of reviewed questions only; there is no free text.
## Compact on purpose: the answers appear on the big card above, not here.

signal question_chosen(question: Dictionary)
signal try_it_pressed
signal replay_pressed
signal done_pressed

const SHOWN_AT_ONCE := 3

var stars: ProgressDots
var replay_button: Button
var _questions: Array
var _asked: Dictionary = {}
var _row: HBoxContainer
var _try_button: Button


func _init(questions: Array, offer_try_it: bool) -> void:
	_questions = questions
	add_theme_constant_override("separation", 12)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	add_child(top)
	var heading := Label.new()
	heading.text = "Ask Yukti Why?"
	heading.add_theme_font_size_override("font_size", 36)
	heading.add_theme_color_override("font_color", UiKit.COLOR_PRIMARY)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	stars = ProgressDots.new(3, "star")
	top.add_child(stars)
	if offer_try_it:
		_try_button = _button("I'll try it for real!", Vector2(300, 80))
		_try_button.pressed.connect(func() -> void:
			_try_button.disabled = true
			try_it_pressed.emit())
		top.add_child(_try_button)
	replay_button = _button("Play again", Vector2(210, 80))
	replay_button.pressed.connect(func() -> void: replay_pressed.emit())
	top.add_child(replay_button)
	var done := _button("All done", Vector2(160, 80))
	done.pressed.connect(func() -> void: done_pressed.emit())
	top.add_child(done)

	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 16)
	add_child(_row)
	_refresh()


func _refresh() -> void:
	for child in _row.get_children():
		child.queue_free()
	var shown := 0
	for q in _questions:
		if _asked.has(q.id):
			continue
		if shown >= SHOWN_AT_ONCE:
			break
		var button := _button(str(q.question), Vector2(0, 96))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_choose.bind(q))
		_row.add_child(button)
		shown += 1
	if shown == 0 and not _questions.is_empty():
		var label := Label.new()
		label.text = "You asked every question. Great thinking!"
		label.add_theme_font_size_override("font_size", 30)
		label.add_theme_color_override("font_color", UiKit.COLOR_TEXT)
		_row.add_child(label)


func _choose(question: Dictionary) -> void:
	_asked[question.id] = true
	question_chosen.emit(question)
	_refresh()


func asked_count() -> int:
	return _asked.size()


func _button(text: String, min_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size", 26)
	return button
