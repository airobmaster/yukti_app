class_name CharacterSlot
extends Control
## Fits a YuktiCharacter into whatever rectangle a layout gives it, and makes
## her react when tapped. Use this instead of placing YuktiCharacter directly.

signal tapped

## Approximate extent of the drawn character (see YuktiCharacter).
const CHARACTER_SIZE := Vector2(300, 445)
const REACTION_SECONDS := 1.2

var character: YuktiCharacter

var _reaction_id: int = 0
var _reacting: bool = false
var _before_pose: String = "idle"
var _before_expression: String = "happy"


func _init() -> void:
	character = YuktiCharacter.new()
	add_child(character)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _notification(what: int) -> void:
	# READY matters when the size was set before the slot entered the tree.
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_READY:
		_fit()


func _fit() -> void:
	var s := minf(size.x / CHARACTER_SIZE.x, size.y / CHARACTER_SIZE.y)
	character.scale = Vector2(s, s)
	character.position = Vector2(size.x / 2.0, size.y - 4.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()
		react()


## True while she is giggling after a tap. Anything that changes her pose on a
## timer (like the Title screen greeting) should wait until this is false.
func is_reacting() -> bool:
	return _reacting


## Giggle and hop, then go back to how she was.
func react() -> void:
	_reaction_id += 1
	var my_id := _reaction_id
	if not _reacting:  # remember the real state, not a giggle from a previous tap
		_before_pose = character.get_pose()
		_before_expression = character.get_expression()
	_reacting = true
	character.set_expression("giggle")
	character.hop()
	# A Timer child (not an await) so nothing runs if the slot is freed meanwhile.
	var timer := Timer.new()
	timer.one_shot = true
	add_child(timer)
	timer.timeout.connect(func() -> void:
		if my_id == _reaction_id:
			character.show_state(_before_pose, _before_expression)
			_reacting = false
		timer.queue_free())
	timer.start(REACTION_SECONDS)
