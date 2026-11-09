class_name InfoButton
extends Control
## The round "i" that opens the grown-ups sheet (sources and links).
## It is a parental gate: it only opens after a press-and-hold, which young
## children rarely sustain. A quick tap just shows a hint.

signal opened

const HOLD_SECONDS := 1.6
const SIZE_PX := 88.0

var _held: float = 0.0
var _holding: bool = false
var _hint: Label
var _hint_left: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(SIZE_PX, SIZE_PX)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	accessibility_name = "For grown-ups: press and hold"
	_hint = Label.new()
	_hint.text = "Grown-ups: press and hold"
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_color", UiKit.COLOR_TEXT)
	_hint.visible = false
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_holding = true
			_held = 0.0
		else:
			if _holding and _held < HOLD_SECONDS and _held > 0.0:
				_show_hint()
			_holding = false
			_held = 0.0
			queue_redraw()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		_show_hint()  # keyboard users get the instruction; opening needs the hold


func _process(delta: float) -> void:
	if _hint_left > 0.0:
		_hint_left -= delta
		if _hint_left <= 0.0:
			_hint.visible = false
	if not _holding:
		return
	_held += delta
	queue_redraw()
	if _held >= HOLD_SECONDS:
		_holding = false
		_held = 0.0
		queue_redraw()
		opened.emit()


func _show_hint() -> void:
	_hint.visible = true
	_hint.reset_size()
	_hint.position = Vector2(size.x - _hint.size.x, size.y + 4.0)
	_hint_left = 2.6


func _draw() -> void:
	var c := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - 4.0
	draw_circle(c, radius, Color.WHITE, true, -1.0, true)
	draw_arc(c, radius, 0.0, TAU, 40, UiKit.COLOR_PRIMARY, 5.0, true)
	if _holding and _held > 0.0:
		draw_arc(c, radius - 9.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(_held / HOLD_SECONDS, 0.0, 1.0), 40, Color("#FDC90A"), 9.0, true)
	var font := UiKit.font()
	if font == null:
		font = ThemeDB.fallback_font
	var text_size := font.get_string_size("i", HORIZONTAL_ALIGNMENT_CENTER, -1, 52)
	draw_string(font, Vector2(c.x - text_size.x / 2.0, c.y + text_size.y * 0.28), "i", HORIZONTAL_ALIGNMENT_CENTER, -1, 52, UiKit.COLOR_PRIMARY)
