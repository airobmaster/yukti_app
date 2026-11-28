extends ScreenBase
## Title screen. Yukti greets in a gentle loop: Namaste (folded hands and a
## small bow), then a wave, then Namaste again. In reduce-motion mode she just
## stays in Namaste.

const NAMASTE_SECONDS := 4.2
const WAVE_SECONDS := 4.0
## Her arms take roughly a second to settle into each pose, and the bow is slow.
const CALM_POSE_SPEED := 3.0
const NOD_SLOWNESS := 2.4
## The face follows the arms a moment later, so nothing changes all at once.
const FACE_DELAY := 0.7

var _slot: CharacterSlot
var _greet_timer: Timer
var _waving: bool = false
var _face_timer: Timer
var _pending_face: String = ""


func _build() -> void:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 48)
	body.add_child(row)

	_slot = CharacterSlot.new()
	_slot.custom_minimum_size = Vector2(420, 0)
	_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot.character.show_mood("namaste")
	row.add_child(_slot)
	_slot.character.pose_speed = CALM_POSE_SPEED
	_slot.character.nod(NOD_SLOWNESS)  # a small, slow bow with the folded hands

	# A Timer node (not an await) drives the loop, so it stops with the screen.
	_greet_timer = Timer.new()
	_greet_timer.one_shot = true
	_greet_timer.timeout.connect(_next_greeting)
	add_child(_greet_timer)
	_face_timer = Timer.new()
	_face_timer.one_shot = true
	_face_timer.timeout.connect(_apply_face)
	add_child(_face_timer)
	if _slot.character.animated:
		_greet_timer.start(NAMASTE_SECONDS)

	# She says hello aloud, so a child who cannot read yet is welcomed too.
	var welcome_timer := Timer.new()
	welcome_timer.one_shot = true
	welcome_timer.timeout.connect(_welcome)
	add_child(welcome_timer)
	welcome_timer.start(0.8)
	_slot.tapped.connect(_replay_welcome)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	row.add_child(column)

	var title := _label("Yukti", 100)
	title.add_theme_color_override("font_color", UiKit.COLOR_PRIMARY)
	column.add_child(title)
	column.add_child(_label("Question Everything with Yukti!", 40))
	column.add_child(_label("Think Smart. Explore More. Be Kind.", 32))

	column.add_child(make_button("Play", func() -> void: SceneNav.go("home"), UiKit.MIN_BUTTON, "play", "play"))
	column.add_child(make_button("For grown-ups", func() -> void: SceneNav.go("parent")))
	if OS.is_debug_build():
		var dev := make_button("Character gallery (dev)", func() -> void: SceneNav.go("gallery"), Vector2(380, 64))
		dev.add_theme_font_size_override("font_size", 24)
		column.add_child(dev)
	for child in column.get_children():
		if child is Button:
			(child as Button).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


## Alternates Namaste and wave. If she is giggling after a tap, wait a moment.
func _next_greeting() -> void:
	if _slot.is_reacting():
		_greet_timer.start(0.5)
		return
	_waving = not _waving
	if _waving:
		_slot.character.set_pose("wave")
		_queue_face("happy")
		_greet_timer.start(WAVE_SECONDS)
	else:
		_slot.character.set_pose("namaste")
		_queue_face("proud")
		_slot.character.nod(NOD_SLOWNESS)
		_greet_timer.start(NAMASTE_SECONDS)


func _welcome() -> void:
	var text := ContentStore.line("title_welcome")
	var narrator := get_node_or_null("/root/Narrator")
	if text != "" and narrator != null:
		narrator.speak(text, NarrationScript.line_id("title_welcome"))


func _replay_welcome() -> void:  # tapping her says it again
	_welcome()


## The expression changes a moment after the arms start moving.
func _queue_face(expression: String) -> void:
	_pending_face = expression
	_face_timer.start(FACE_DELAY)


func _apply_face() -> void:
	if _slot.is_reacting():  # she is giggling after a tap; try again shortly
		_face_timer.start(0.3)
		return
	_slot.character.set_expression(_pending_face)


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
