class_name RoomPictures
extends RefCounted
## Flat vector pictures for "Clean Your Room": six things lying around and
## the three places they belong. Drawn in code like the rest of the art
## (placeholder style that an illustrator can replace). `r` is the half-size.

const OUTLINE := Color("#5C3BA6")
const THING_IDS := ["teddy", "ball", "storybook", "picturebook", "sock", "tshirt"]
const PLACE_IDS := ["toybox", "shelf", "basket"]
const WOOD := Color("#B9824F")
const WOOD_DARK := Color("#8F5F33")


## One thing to tidy.
class ThingPicture extends Control:
	var kind: String = ""

	func _init(thing_id: String = "") -> void:
		kind = thing_id
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(80, 80)

	func _draw() -> void:
		RoomPictures.draw_thing(self, kind, size / 2.0, minf(size.x, size.y) / 2.0 * 0.9)


## A place things belong in.
class PlacePicture extends Control:
	var kind: String = ""

	func _init(place_id: String = "") -> void:
		kind = place_id
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(80, 80)

	func _draw() -> void:
		RoomPictures.draw_place(self, kind, size / 2.0, minf(size.x, size.y) / 2.0 * 0.95)


static func _poly(ci: CanvasItem, points: PackedVector2Array, fill: Color, line_width: float) -> void:
	ci.draw_colored_polygon(points, fill)
	var outline := points.duplicate()
	outline.append(points[0])
	ci.draw_polyline(outline, OUTLINE, line_width, true)  # also smooths the edge (no MSAA in Compatibility)


static func _rect(ci: CanvasItem, c: Vector2, r: float, x0: float, y0: float, x1: float, y1: float, fill: Color, radius: float = 0.08) -> void:
	_poly(ci, Shapes.rounded_rect(Rect2(c + Vector2(x0, y0) * r, Vector2(x1 - x0, y1 - y0) * r), radius * r), fill, maxf(2.0, r * 0.045))


static func _circle(ci: CanvasItem, c: Vector2, radius: float, fill: Color, line_width: float) -> void:
	ci.draw_circle(c, radius, fill, true, -1.0, true)
	ci.draw_arc(c, radius, 0.0, TAU, 28, OUTLINE, line_width, true)


static func draw_thing(ci: CanvasItem, thing_id: String, c: Vector2, r: float) -> void:
	var w := maxf(2.0, r * 0.045)
	match thing_id:
		"teddy":
			var fur := Color("#C98A52")
			_circle(ci, c + Vector2(-0.34, -0.72) * r, r * 0.17, fur, w)  # ears
			_circle(ci, c + Vector2(0.34, -0.72) * r, r * 0.17, fur, w)
			_poly(ci, Shapes.ellipse(c + Vector2(0, 0.42) * r, r * 0.5, r * 0.46), fur, w)  # body
			_poly(ci, Shapes.ellipse(c + Vector2(-0.55, 0.3) * r, r * 0.17, r * 0.27, 0.4), fur, w)  # arms
			_poly(ci, Shapes.ellipse(c + Vector2(0.55, 0.3) * r, r * 0.17, r * 0.27, -0.4), fur, w)
			_circle(ci, c + Vector2(-0.28, 0.88) * r, r * 0.17, fur, w)  # feet
			_circle(ci, c + Vector2(0.28, 0.88) * r, r * 0.17, fur, w)
			_circle(ci, c + Vector2(0, -0.35) * r, r * 0.45, fur, w)  # head
			_circle(ci, c + Vector2(0, -0.22) * r, r * 0.18, Color("#F6DDB8"), w)  # muzzle
			ci.draw_circle(c + Vector2(-0.16, -0.46) * r, r * 0.05, OUTLINE, true, -1.0, true)
			ci.draw_circle(c + Vector2(0.16, -0.46) * r, r * 0.05, OUTLINE, true, -1.0, true)
			ci.draw_circle(c + Vector2(0, -0.27) * r, r * 0.06, OUTLINE, true, -1.0, true)
			_poly(ci, PackedVector2Array([c + Vector2(-0.14, 0.12) * r, c + Vector2(0.14, 0.12) * r, c + Vector2(0.0, 0.28) * r]), Color("#E8453C"), w)  # bow
		"ball":
			_circle(ci, c, r * 0.78, Color("#E8453C"), w)
			_poly(ci, Shapes.ellipse(c, r * 0.78, r * 0.22, -0.5), Color.WHITE, w)
			_poly(ci, Shapes.star(c + Vector2(-0.05, -0.05) * r, r * 0.26, r * 0.1), Color("#FDC90A"), w)
			ci.draw_arc(c, r * 0.58, PI * 1.05, PI * 1.35, 8, Color(1, 1, 1, 0.55), r * 0.07, true)
		"storybook":
			_rect(ci, c, r, -0.6, -0.85, 0.62, 0.85, Color("#3F7FBF"), 0.06)
			_rect(ci, c, r, -0.6, -0.85, -0.4, 0.85, Color("#2F5F94"), 0.04)  # spine
			_rect(ci, c, r, 0.5, -0.75, 0.62, 0.75, Color.WHITE, 0.02)  # pages
			_poly(ci, Shapes.star(c + Vector2(0.05, -0.15) * r, r * 0.3, r * 0.12), Color("#FDC90A"), w)
			ci.draw_line(c + Vector2(-0.2, 0.45) * r, c + Vector2(0.3, 0.45) * r, Color(1, 1, 1, 0.8), r * 0.07, true)
		"picturebook":
			_rect(ci, c, r, -0.62, -0.78, 0.62, 0.78, Color("#4FA83D"), 0.06)
			_rect(ci, c, r, -0.62, -0.78, -0.42, 0.78, Color("#2F7F2A"), 0.04)
			_circle(ci, c + Vector2(0.1, -0.3) * r, r * 0.22, Color("#FDC90A"), w)  # a sun
			_poly(ci, PackedVector2Array([c + Vector2(-0.3, 0.55) * r, c + Vector2(0.1, 0.05) * r, c + Vector2(0.5, 0.55) * r]), Color("#9CD67A"), w)  # a hill
		"sock":
			var sock := PackedVector2Array([
				c + Vector2(-0.32, -0.88) * r, c + Vector2(0.32, -0.88) * r, c + Vector2(0.32, 0.1) * r,
				c + Vector2(0.85, 0.42) * r, c + Vector2(0.55, 0.88) * r, c + Vector2(-0.1, 0.62) * r, c + Vector2(-0.32, 0.3) * r])
			_poly(ci, sock, Color("#F9527F"), w)
			_rect(ci, c, r, -0.34, -0.9, 0.34, -0.6, Color("#FFFFFF"), 0.04)  # cuff
			for y in [-0.3, 0.0]:
				ci.draw_line(c + Vector2(-0.3, y) * r, c + Vector2(0.3, y) * r, Color.WHITE, r * 0.1, true)
		"tshirt":
			_poly(ci, PackedVector2Array([
				c + Vector2(-0.26, -0.78) * r, c + Vector2(0.26, -0.78) * r, c + Vector2(0.88, -0.42) * r, c + Vector2(0.62, -0.02) * r,
				c + Vector2(0.46, -0.14) * r, c + Vector2(0.46, 0.82) * r, c + Vector2(-0.46, 0.82) * r, c + Vector2(-0.46, -0.14) * r,
				c + Vector2(-0.62, -0.02) * r, c + Vector2(-0.88, -0.42) * r]), Color("#14B8B0"), w)
			_poly(ci, Shapes.star(c + Vector2(0, 0.25) * r, r * 0.26, r * 0.1), Color("#FDC90A"), w)
			ci.draw_arc(c + Vector2(0, -0.78) * r, r * 0.2, 0.0, PI, 10, OUTLINE, w, true)


static func draw_place(ci: CanvasItem, place_id: String, c: Vector2, r: float) -> void:
	var w := maxf(2.0, r * 0.045)
	match place_id:
		"toybox":
			_rect(ci, c, r, -0.8, -0.1, 0.8, 0.85, WOOD, 0.08)
			_rect(ci, c, r, -0.92, -0.5, 0.92, -0.08, WOOD_DARK, 0.08)  # lid
			_poly(ci, Shapes.star(c + Vector2(0, 0.38) * r, r * 0.3, r * 0.12), Color("#FDC90A"), w)
			_circle(ci, c + Vector2(-0.45, -0.58) * r, r * 0.17, Color("#C98A52"), w)  # a teddy ear peeking out
		"shelf":
			_rect(ci, c, r, -0.85, -0.9, 0.85, 0.9, WOOD, 0.06)
			_rect(ci, c, r, -0.72, -0.78, 0.72, 0.78, Color("#F1D7AE"), 0.03)
			for shelf_y in [-0.02, 0.78]:
				_rect(ci, c, r, -0.78, shelf_y - 0.06, 0.78, shelf_y + 0.1, WOOD_DARK, 0.03)
			var colours := [Color("#3F7FBF"), Color("#E8453C"), Color("#4FA83D"), Color("#FDC90A")]
			for i in 4:
				var x := -0.55 + 0.3 * float(i)
				_rect(ci, c, r, x, -0.58, x + 0.22, -0.08, colours[i], 0.02)
				_rect(ci, c, r, x + 0.04, 0.2, x + 0.26, 0.72, colours[(i + 2) % 4], 0.02)
		"basket":
			_poly(ci, Shapes.ellipse(c + Vector2(0.05, -0.28) * r, r * 0.45, r * 0.18, -0.25), Color("#9CD0EC"), w)  # clothes peeking out
			_poly(ci, PackedVector2Array([c + Vector2(-0.82, -0.2) * r, c + Vector2(0.82, -0.2) * r, c + Vector2(0.62, 0.88) * r, c + Vector2(-0.62, 0.88) * r]), Color("#E9B77A"), w)
			for y in [0.05, 0.3, 0.55, 0.78]:
				ci.draw_line(c + Vector2(-0.75 + (y + 0.2) * 0.2, y) * r, c + Vector2(0.75 - (y + 0.2) * 0.2, y) * r, Color("#B9824F"), r * 0.06, true)
			for x in [-0.4, 0.0, 0.4]:
				ci.draw_line(c + Vector2(x, -0.15) * r, c + Vector2(x * 0.75, 0.85) * r, Color("#B9824F"), r * 0.05, true)
			_rect(ci, c, r, -0.9, -0.3, 0.9, -0.12, Color("#B9824F"), 0.06)  # rim
