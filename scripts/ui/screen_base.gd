class_name ScreenBase
extends Control
## Shared look and helpers for every screen. Subclasses override _build().

const SCREEN_MARGIN := 48

var body: VBoxContainer


## Screens with a fully custom layout (the home scene) return false and build
## everything themselves in _build().
func _standard_layout() -> bool:
	return true


func _ready() -> void:
	theme = UiKit.make_theme()
	if not _standard_layout():
		_build()
		return
	var background := ColorRect.new()
	background.color = UiKit.COLOR_BG
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, SCREEN_MARGIN)
	add_child(margin)

	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 24)
	margin.add_child(body)
	_build()


func _build() -> void:
	pass


func add_text(text: String, size: int = UiKit.FONT_BODY, center: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if center:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(label)
	return label


## `glyph` adds a picture to the button (see Glyphs.ACTIONS) for children who
## cannot read yet. The words always stay.
func make_button(text: String, on_press: Callable, min_size: Vector2 = UiKit.MIN_BUTTON, glyph: String = "", speak_key: String = "") -> Button:
	var button: Button = GlyphButton.new(glyph) if glyph != "" else Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(on_press)
	if speak_key != "":
		# Hovering (mouse) or focusing reads the label aloud; a tap still acts at once.
		ListenGate.attach(button, NarrationScript.BUTTONS.get(speak_key, text), NarrationScript.button_id(speak_key), Callable(), false)
	return button


func add_button(text: String, on_press: Callable) -> Button:
	var button := make_button(text, on_press)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(button)
	return button


func add_expander() -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(spacer)


## Heading row with a Back button on the left. Used by every screen but Title.
func add_header(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 32)
	row.add_child(make_button("Back", SceneNav.go_back, Vector2(200, 96), "back", "back"))
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", UiKit.FONT_HEADING)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	body.add_child(row)
	return row


## A scrolling column that fills the remaining space; returns the inner box.
func add_scroll_column() -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 20)
	scroll.add_child(column)
	return column
