class_name SpeechBubble
extends Control
## Yukti's speech bubble: rounded panel, wrapped text, and a tail pointing
## toward the speaker. Text only for now; narration audio comes later.

enum Tail { NONE, DOWN_LEFT, DOWN_RIGHT, LEFT, RIGHT }

signal tapped

const BORDER := Color("#5C3BA6")

var tail: Tail = Tail.DOWN_LEFT
## Text size; smaller on busy screens so the speaker keeps room.
var font_size: int = UiKit.FONT_BODY:
	set(value):
		font_size = value
		if _label != null:
			_label.add_theme_font_size_override("font_size", value)
var _max_width: float = 560.0
var _panel: PanelContainer
var _label: Label
var _tail_node: Control
var _speaker_node: Control
var _tappable: bool = false


func _init(text: String = "", max_width: float = 560.0, tail_side: Tail = Tail.DOWN_LEFT) -> void:
	tail = tail_side
	_max_width = max_width
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.border_color = BORDER
	style.set_border_width_all(5)
	style.set_corner_radius_all(32)
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", UiKit.FONT_BODY)
	_label.add_theme_color_override("font_color", UiKit.COLOR_TEXT)
	_panel.add_child(_label)

	# Drawn last so the tail sits on top of the panel border.
	_tail_node = Control.new()
	_tail_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tail_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tail_node.draw.connect(_draw_tail)
	add_child(_tail_node)

	# A small speaker picture: "tap me to hear it again".
	_speaker_node = Control.new()
	_speaker_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker_node.anchor_left = 1.0
	_speaker_node.anchor_right = 1.0
	_speaker_node.offset_left = -64.0
	_speaker_node.offset_right = -20.0
	_speaker_node.offset_top = 16.0
	_speaker_node.offset_bottom = 60.0
	_speaker_node.visible = false
	_speaker_node.draw.connect(func() -> void:
		Glyphs.draw(_speaker_node, "speaker", _speaker_node.size / 2.0, 34.0, BORDER))
	add_child(_speaker_node)

	_panel.minimum_size_changed.connect(_sync_min_size)
	set_text(text)


## Make the bubble tappable (it re-reads its line aloud) and show a speaker
## picture, so a child who cannot read knows she can hear it again.
func set_tappable(on: bool) -> void:
	_tappable = on
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	_speaker_node.visible = on
	_panel.get_theme_stylebox("panel").content_margin_right = 76.0 if on else 30.0
	_sync_min_size()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _tappable and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var narrator := get_node_or_null("/root/Narrator")
		if narrator != null:
			narrator.replay()
		tapped.emit()


func set_text(text: String) -> void:
	_label.text = text
	# Autowrap needs a width; short lines get a narrow bubble.
	_label.custom_minimum_size.x = minf(_max_width - 60.0, float(text.length()) * 21.0)
	_sync_min_size()


func _sync_min_size() -> void:
	custom_minimum_size = _panel.get_combined_minimum_size()


func _draw_tail() -> void:
	var s := size
	var pts := PackedVector2Array()
	match tail:
		Tail.NONE:
			return
		Tail.DOWN_LEFT:
			pts = PackedVector2Array([Vector2(50, s.y - 3), Vector2(100, s.y - 3), Vector2(30, s.y + 36)])
		Tail.DOWN_RIGHT:
			pts = PackedVector2Array([Vector2(s.x - 100, s.y - 3), Vector2(s.x - 50, s.y - 3), Vector2(s.x - 30, s.y + 36)])
		Tail.LEFT:
			pts = PackedVector2Array([Vector2(3, s.y / 2.0 - 24), Vector2(3, s.y / 2.0 + 24), Vector2(-36, s.y / 2.0 + 8)])
		Tail.RIGHT:
			pts = PackedVector2Array([Vector2(s.x - 3, s.y / 2.0 - 24), Vector2(s.x - 3, s.y / 2.0 + 24), Vector2(s.x + 36, s.y / 2.0 + 8)])
	_tail_node.draw_colored_polygon(pts, Color.WHITE)
	_tail_node.draw_polyline(PackedVector2Array([pts[0], pts[2], pts[1]]), BORDER, 5.0, true)
	_tail_node.draw_line(pts[0], pts[1], Color.WHITE, 8.0)
