class_name UiKit
extends RefCounted
## Tiny design system: PLACEHOLDER colours/sizes until the visual style is
## decided. Change them here and every screen follows.

const COLOR_BG := Color("#FFF4DC")
const COLOR_PRIMARY := Color("#5C3BA6")  # brand purple from the character board
const COLOR_PRIMARY_PRESSED := Color("#46297F")
const COLOR_SECONDARY := Color("#7A7AA0")
const COLOR_DISABLED := Color("#C9C9D1")
const COLOR_TEXT := Color("#2B2B3A")

## Minimum touch target in reference pixels (viewport is 1280x720, so about
## 8% of the screen height; comfortably above the ~9 mm guideline).
const MIN_BUTTON := Vector2(280, 96)
const FONT_BODY := 36
const FONT_HEADING := 56
const FONT_TITLE := 110


const FONT_PATH := "res://assets/fonts/Fredoka.ttf"
static var _font: Font


## Fredoka (SIL OFL, see assets/fonts/Fredoka-OFL.txt) at medium weight.
## Returns null if the file is missing, so the engine's default font is used.
static func font() -> Font:
	if _font == null:
		var base := load(FONT_PATH) as FontFile
		if base == null:
			return null
		var variation := FontVariation.new()
		variation.base_font = base
		var server := TextServerManager.get_primary_interface()
		if server != null:
			variation.variation_opentype = {server.name_to_tag("wght"): 500}
		_font = variation
	return _font


static func make_theme() -> Theme:
	var theme := Theme.new()
	if font() != null:
		theme.default_font = font()
	theme.default_font_size = FONT_BODY
	theme.set_color("font_color", "Label", COLOR_TEXT)
	theme.set_stylebox("normal", "Button", _box(COLOR_PRIMARY))
	theme.set_stylebox("hover", "Button", _box(COLOR_PRIMARY))
	theme.set_stylebox("pressed", "Button", _box(COLOR_PRIMARY_PRESSED))
	theme.set_stylebox("disabled", "Button", _box(COLOR_DISABLED))
	theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), COLOR_TEXT, 6))
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		theme.set_color(color_name, "Button", Color.WHITE)
	theme.set_constant("h_separation", "Button", 12)
	return theme


static func _box(fill: Color, border: Color = Color(0, 0, 0, 0), border_width: int = 0) -> StyleBoxFlat:
	return box(fill, border, border_width, 20.0)


## A rounded button background. `left_margin` leaves room for a picture.
static func box(fill: Color, border: Color = Color(0, 0, 0, 0), border_width: int = 0, left_margin: float = 20.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(28)
	style.set_content_margin_all(20)
	style.content_margin_left = left_margin
	style.border_color = border
	style.set_border_width_all(border_width)
	return style
