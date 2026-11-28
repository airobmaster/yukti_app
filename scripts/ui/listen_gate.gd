class_name ListenGate
extends Node
## Lets a child HEAR a choice before making it, so the choices make sense even
## if they cannot read the words.
##
##  - Mouse: hovering over the button reads it aloud; clicking chooses it.
##  - Touch: the FIRST tap reads it aloud and highlights it; a SECOND tap on the
##    same button chooses it. Tapping another button moves the highlight.
##  - If Read aloud is off, or the device has no voice, one tap chooses at once.
##
## Add it with ListenGate.attach(button, "Is it wet hands?", id, action):
## the gate then owns the button's choosing (connect `action`, not `pressed`).
## Without an `action` it only reads the button when hovered or focused, and
## the button keeps its own `pressed` connection.

const HOVER_DELAY := 0.15  # a touch also "hovers" for an instant; ignore that
const ARM_SECONDS := 6.0   # a highlighted choice relaxes after a while
## Yukti says "tap again if it's this one" for the first few touches of a
## session; after that the question alone is enough and the badge remains.
const HINT_TIMES := 3
const GREEN := Color("#2E9E4F")

## The choice currently highlighted (only one at a time).
static var _armed: ListenGate = null
static var _hints_spoken: int = 0

var spoken: String = ""
var narration_id: String = ""
var confirm_on_touch: bool = true

var _button: Button
var _action: Callable
var _hover_allowed: Callable  # optional: return false to switch hover reading off (for example while an answer is read)
var _hover_timer: Timer
var _arm_timer: Timer
var _touch_press: bool = false
var _badge: PanelContainer
var _pulse: float = 0.0


## The little "tick - Tap again" tag shown on a highlighted choice: a tick is
## understood without words, and the text helps children who can read.
class TapAgainBadge extends PanelContainer:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = ListenGate.GREEN
		style.set_corner_radius_all(22)
		style.content_margin_left = 12
		style.content_margin_right = 14
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		add_theme_stylebox_override("panel", style)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		add_child(row)
		var tick := Control.new()
		tick.custom_minimum_size = Vector2(30, 30)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tick.draw.connect(func() -> void: Glyphs.draw(tick, "tick", tick.size / 2.0, 22.0, Color.WHITE))
		row.add_child(tick)
		var label := Label.new()
		label.text = "Tap again"
		label.add_theme_font_size_override("font_size", 22)
		label.add_theme_color_override("font_color", Color.WHITE)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(label)


static func attach(button: Button, spoken_text: String, id: String, action: Callable = Callable(), confirm: bool = true, hover_allowed: Callable = Callable()) -> ListenGate:
	var gate := ListenGate.new()
	gate.spoken = spoken_text
	gate.narration_id = id
	gate.confirm_on_touch = confirm
	gate._button = button
	gate._action = action
	gate._hover_allowed = hover_allowed
	button.add_child(gate)
	return gate


func _ready() -> void:
	_hover_timer = Timer.new()
	_hover_timer.one_shot = true
	_hover_timer.timeout.connect(_speak_hover)
	add_child(_hover_timer)
	_arm_timer = Timer.new()
	_arm_timer.one_shot = true
	_arm_timer.timeout.connect(_disarm)
	add_child(_arm_timer)
	_button.mouse_entered.connect(func() -> void: _hover_timer.start(HOVER_DELAY))
	_button.mouse_exited.connect(func() -> void: _hover_timer.stop())
	_button.focus_entered.connect(_speak_hover)  # keyboard and switch users hear it too
	_button.gui_input.connect(_on_input)
	if _action.is_valid():
		_button.pressed.connect(_on_pressed)


func is_armed() -> bool:
	return _armed == self


func has_badge() -> bool:
	return _badge != null and _badge.visible


func _process(delta: float) -> void:
	# a gentle pulse on the badge (not in reduce-motion mode)
	if _badge == null or not _badge.visible:
		return
	var store := get_node_or_null("/root/SaveStore")
	if store != null and store.get("reduced_motion") == true:
		return
	_pulse += delta * 6.0
	_badge.pivot_offset = _badge.size / 2.0
	_badge.scale = Vector2.ONE * (1.0 + 0.08 * sin(_pulse))


func _exit_tree() -> void:
	if _armed == self:
		_armed = null


## A tap from a touchscreen arrives as an emulated mouse press (device -1).
func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_touch_press = event.device == InputEvent.DEVICE_ID_EMULATION
		_hover_timer.stop()  # the press will say it; do not say it twice


func _on_pressed() -> void:
	if _needs_confirm() and _touch_press and not is_armed():
		_arm()
		_speak_and_explain()
		return
	_disarm()
	_touch_press = false
	_action.call()


func _needs_confirm() -> bool:
	if not confirm_on_touch:
		return false
	var narrator := get_node_or_null("/root/Narrator")
	return narrator != null and narrator.is_enabled() and narrator.is_available()


## A pointer (or keyboard focus) is resting on this choice. This is passive, so
## it waits for Yukti to finish her own sentence rather than cutting her off.
func _speak_hover() -> void:
	if _button == null or _button.disabled or not _button.is_visible_in_tree():
		return
	if _hover_allowed.is_valid() and not bool(_hover_allowed.call()):
		return  # hover reading is switched off right now (an answer is being read)
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null and spoken != "":
		narrator.speak_hover(spoken, narration_id, _still_on_choice)


## Is the pointer (or focus) still on this choice? Checked when Yukti has
## finished, so she reads the choice you are on now, not the one you passed.
func _still_on_choice() -> bool:
	return _button != null and is_instance_valid(_button) and not _button.disabled and _button.is_visible_in_tree() \
			and (_button.is_hovered() or _button.has_focus())


## Says the choice, then (for the first few touches) how to pick it, so a child
## who cannot read learns that a second tap chooses.
func _speak_and_explain() -> void:
	if _button == null or _button.disabled:
		return
	var narrator := get_node_or_null("/root/Narrator")
	if narrator == null or spoken == "":
		return
	var items: Array = [{"text": spoken, "id": narration_id}]
	var content := get_node_or_null("/root/ContentStore")
	var hint := str(content.call("line", "tap_again")) if content != null else ""
	if hint != "" and _hints_spoken < HINT_TIMES:
		items.append({"text": hint, "id": NarrationScript.line_id("tap_again")})
		_hints_spoken += 1
	narrator.speak_all(items)


func _arm() -> void:
	if _armed != null and is_instance_valid(_armed) and _armed != self:
		_armed._disarm()
	_armed = self
	_button.pivot_offset = _button.size / 2.0
	_button.scale = Vector2(1.04, 1.04)
	_button.self_modulate = Color(1.0, 0.93, 0.55)  # tints the card only, not its picture or badge
	if _badge == null:
		_badge = TapAgainBadge.new()
		_badge.anchor_left = 0.5
		_badge.anchor_right = 0.5
		_badge.offset_left = -78.0
		_badge.offset_right = 78.0
		_badge.offset_top = -14.0
		_badge.offset_bottom = 28.0
		_badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_button.add_child(_badge)
	_badge.visible = true
	_pulse = 0.0
	_arm_timer.start(ARM_SECONDS)


func _disarm() -> void:
	if _badge != null:
		_badge.visible = false
	if _button != null and is_instance_valid(_button):
		_button.scale = Vector2.ONE
		_button.self_modulate = Color.WHITE
	if _armed == self:
		_armed = null
	if _arm_timer != null:
		_arm_timer.stop()
