class_name GlyphButton
extends Button
## A button with a picture on its left (a play arrow, a back arrow, a book...),
## so children who cannot read yet can tell what it does. The words stay as
## well: for children who can read, and for grown-ups.
## `glyph` is an action from Glyphs.ACTIONS, or "topic:<id>" for a topic picture.

const DEFAULT_BOX := 56.0

var glyph: String = ""
var glyph_box: float = DEFAULT_BOX


class GlyphNode extends Control:
	var kind: String = ""

	func _init(glyph_kind: String) -> void:
		kind = glyph_kind
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		if kind.begins_with("topic:"):
			draw_circle(c, size.x / 2.0, Color.WHITE, true, -1.0, true)  # a white disc so the colours show
			Glyphs.draw(self, kind, c, size.x * 0.8, Color.WHITE)
		else:
			Glyphs.draw(self, kind, c, size.x * 0.6, Color.WHITE)


func _init(glyph_kind: String = "", box_size: float = DEFAULT_BOX) -> void:
	glyph = glyph_kind
	glyph_box = box_size
	var left := 14.0 + glyph_box + 8.0  # room for the picture
	add_theme_stylebox_override("normal", UiKit.box(UiKit.COLOR_PRIMARY, Color(0, 0, 0, 0), 0, left))
	add_theme_stylebox_override("hover", UiKit.box(UiKit.COLOR_PRIMARY, Color(0, 0, 0, 0), 0, left))
	add_theme_stylebox_override("pressed", UiKit.box(UiKit.COLOR_PRIMARY_PRESSED, Color(0, 0, 0, 0), 0, left))
	add_theme_stylebox_override("disabled", UiKit.box(UiKit.COLOR_DISABLED, Color(0, 0, 0, 0), 0, left))
	add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), UiKit.COLOR_TEXT, 6, left))
	if glyph != "":
		var node := GlyphNode.new(glyph)
		node.anchor_left = 0.0
		node.anchor_right = 0.0
		node.anchor_top = 0.5
		node.anchor_bottom = 0.5
		node.offset_left = 14.0
		node.offset_right = 14.0 + glyph_box
		node.offset_top = -glyph_box / 2.0
		node.offset_bottom = glyph_box / 2.0
		add_child(node)
