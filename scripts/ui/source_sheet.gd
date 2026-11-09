class_name SourceSheet
extends Control
## The grown-ups sheet: where the content comes from, with a button to open
## each source in the browser. Only ever shown after the InfoButton gate.
## Scrolls if the text is longer than the screen.

signal closed

const WIDTH := 900.0

var _sources: Array
var _status: Label
var _margin: MarginContainer


func _init(body_text: String, sources: Array, draft_warning: bool) -> void:
	_sources = sources
	theme = UiKit.make_theme()  # look right wherever it is added
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(32)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	_margin.add_child(panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	panel.add_child(outer)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 14)
	scroll.add_child(column)

	column.add_child(_label("For grown-ups", 40, UiKit.COLOR_PRIMARY))
	if body_text != "":
		column.add_child(_label(body_text, 26, UiKit.COLOR_TEXT))
	if draft_warning:
		column.add_child(_label("Development build: this content is still a draft and has not been approved by specialist reviewers.", 22, Color("#B3261E")))
	for source in sources:
		column.add_child(_label("%s: %s" % [source.get("organisation", ""), source.get("title", "")], 26, UiKit.COLOR_TEXT))
		var open_button := Button.new()
		open_button.text = "Open this page in your web browser"
		open_button.custom_minimum_size = Vector2(0, 72)
		open_button.add_theme_font_size_override("font_size", 26)
		open_button.pressed.connect(_open.bind(str(source.get("url", ""))))
		column.add_child(open_button)
	if not sources.is_empty():
		column.add_child(_label("This leaves Yukti and opens your web browser. Yukti itself never goes online.", 22, UiKit.COLOR_TEXT))
	_status = _label("", 22, Color("#B3261E"))
	column.add_child(_status)

	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 80)
	close.add_theme_font_size_override("font_size", 28)
	close.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	outer.add_child(close)
	_fit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit()


func _fit() -> void:
	if _margin == null:
		return
	var side := int(maxf(24.0, (size.x - WIDTH) / 2.0))
	_margin.add_theme_constant_override("margin_left", side)
	_margin.add_theme_constant_override("margin_right", side)
	_margin.add_theme_constant_override("margin_top", 28)
	_margin.add_theme_constant_override("margin_bottom", 28)


func _open(url: String) -> void:
	if not ExternalLinks.open(url, _sources):
		_status.text = "Sorry, that page could not be opened."


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
