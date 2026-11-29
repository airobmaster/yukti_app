class_name WastePictures
extends RefCounted
## Flat vector pictures for "Sort the Waste": the things to sort and the bins.
## Drawn in code like the rest of the art (placeholder style that an
## illustrator can replace). `r` is the half-size of the drawing box.

const OUTLINE := Color("#5C3BA6")
const GREY := Color("#9AA9B6")
const ITEM_IDS := ["paper", "banana", "crisps", "bottle", "apple", "tissue", "can"]


## A picture of one thing to sort. Draws nothing for an unknown id.
class ItemPicture extends Control:
	var kind: String = ""

	func _init(item_id: String = "") -> void:
		kind = item_id
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(120, 120)

	func show_item(item_id: String) -> void:
		kind = item_id
		queue_redraw()

	func _draw() -> void:
		WastePictures.draw_item(self, kind, size / 2.0, minf(size.x, size.y) / 2.0 * 0.9)


## A bin with a lid and a symbol on the front.
class BinPicture extends Control:
	var bin_id: String = ""
	var color: Color = Color("#3F7FBF")

	func _init(id: String = "", bin_color: Color = Color("#3F7FBF")) -> void:
		bin_id = id
		color = bin_color
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(80, 80)

	func _draw() -> void:
		WastePictures.draw_bin(self, bin_id, color, size / 2.0, minf(size.x, size.y) / 2.0 * 0.95)


static func _poly(ci: CanvasItem, points: PackedVector2Array, fill: Color, line_width: float = 3.0) -> void:
	ci.draw_colored_polygon(points, fill)
	var outline := points.duplicate()
	outline.append(points[0])
	ci.draw_polyline(outline, OUTLINE, line_width, true)  # also smooths the edge (no MSAA in Compatibility)


static func _rect(ci: CanvasItem, c: Vector2, r: float, x0: float, y0: float, x1: float, y1: float, fill: Color, radius: float = 0.1) -> void:
	_poly(ci, Shapes.rounded_rect(Rect2(c + Vector2(x0, y0) * r, Vector2(x1 - x0, y1 - y0) * r), radius * r), fill, maxf(2.0, r * 0.04))


static func draw_item(ci: CanvasItem, item_id: String, c: Vector2, r: float) -> void:
	var w := maxf(2.0, r * 0.04)
	match item_id:
		"paper":
			_rect(ci, c + Vector2(0.12, 0.06) * r, r, -0.65, -0.85, 0.65, 0.85, Color("#E4EAF0"), 0.08)  # the sheet behind
			_rect(ci, c, r, -0.65, -0.85, 0.65, 0.85, Color.WHITE, 0.08)
			_rect(ci, c, r, -0.45, -0.68, 0.45, -0.38, Color("#5B6B7A"), 0.04)  # headline
			for i in 5:
				var y := -0.15 + 0.2 * float(i)
				ci.draw_line(c + Vector2(-0.45, y) * r, c + Vector2(0.45 if i % 2 == 0 else 0.2, y) * r, GREY, r * 0.07, true)
		"bottle":
			_rect(ci, c, r, -0.38, -0.2, 0.38, 0.92, Color("#BFE3F7"), 0.22)
			_poly(ci, PackedVector2Array([c + Vector2(-0.38, -0.12) * r, c + Vector2(-0.16, -0.62) * r, c + Vector2(0.16, -0.62) * r, c + Vector2(0.38, -0.12) * r]), Color("#BFE3F7"), w)
			_rect(ci, c, r, -0.2, -0.95, 0.2, -0.62, Color("#3F7FBF"), 0.06)  # cap
			_rect(ci, c, r, -0.38, 0.12, 0.38, 0.55, Color("#FFFFFF"), 0.04)  # label
			ci.draw_line(c + Vector2(-0.22, -0.05) * r, c + Vector2(-0.22, 0.05) * r, Color.WHITE, r * 0.08, true)
		"can":
			_rect(ci, c, r, -0.52, -0.62, 0.52, 0.8, Color("#C9D2DA"), 0.06)
			_rect(ci, c, r, -0.52, -0.15, 0.52, 0.4, Color("#E8453C"), 0.02)  # label
			_poly(ci, Shapes.ellipse(c + Vector2(0, -0.62) * r, r * 0.52, r * 0.17), Color("#E6ECF1"), w)  # top
			ci.draw_line(c + Vector2(-0.2, -0.62) * r, c + Vector2(0.2, -0.62) * r, GREY, r * 0.05, true)
		"banana":
			# the skin: a curved, tapering crescent with two flaps opened at one end
			_poly(ci, Shapes.ellipse(c + Vector2(-0.62, 0.28) * r, r * 0.4, r * 0.14, 0.9), Color("#F5C518"), w)
			_poly(ci, Shapes.ellipse(c + Vector2(-0.5, 0.52) * r, r * 0.4, r * 0.14, 0.2), Color("#F5C518"), w)
			var crescent := PackedVector2Array()
			var center := c + Vector2(0.0, -0.8) * r
			for i in 13:
				var t := float(i) / 12.0
				var a := deg_to_rad(52.0 + 76.0 * t)
				crescent.append(center + Vector2(cos(a), sin(a)) * r * 1.5)
			for i in 13:
				var t := 1.0 - float(i) / 12.0
				var a := deg_to_rad(52.0 + 76.0 * t)
				crescent.append(center + Vector2(cos(a), sin(a)) * r * (1.5 - 0.5 * sin(t * PI)))
			_poly(ci, crescent, Color("#FDD835"), w)
			ci.draw_circle(center + Vector2(cos(deg_to_rad(52.0)), sin(deg_to_rad(52.0))) * r * 1.5, r * 0.08, Color("#7A4A2A"), true, -1.0, true)
			for spot in [Vector2(-0.15, 0.5), Vector2(0.25, 0.46), Vector2(0.55, 0.3)]:
				ci.draw_circle(c + spot * r, r * 0.04, Color("#9A6A2A"), true, -1.0, true)
		"apple":
			_poly(ci, Shapes.ellipse(c + Vector2(0, -0.5) * r, r * 0.62, r * 0.36), Color("#E8453C"), w)
			_poly(ci, Shapes.ellipse(c + Vector2(0, 0.5) * r, r * 0.62, r * 0.36), Color("#E8453C"), w)
			_rect(ci, c, r, -0.24, -0.5, 0.24, 0.5, Color("#FFF1C9"), 0.1)  # the core
			for y in [-0.15, 0.15]:
				ci.draw_circle(c + Vector2(0, y) * r, r * 0.07, Color("#7A4A2A"), true, -1.0, true)
			ci.draw_line(c + Vector2(0, -0.82) * r, c + Vector2(0.06, -1.0) * r, Color("#7A4A2A"), r * 0.1, true)
		"crisps":
			var bag := PackedVector2Array()
			for i in 9:
				bag.append(c + Vector2(-0.6 + 0.15 * float(i), -0.85 if i % 2 == 0 else -0.7) * r)
			bag.append(c + Vector2(0.5, 0.0) * r)
			for i in 9:
				bag.append(c + Vector2(0.62 - 0.155 * float(i), 0.7 if i % 2 == 0 else 0.85) * r)
			bag.append(c + Vector2(-0.5, 0.0) * r)
			_poly(ci, bag, Color("#F58B25"), w)
			ci.draw_circle(c + Vector2(0, -0.02) * r, r * 0.3, Color("#FDC90A"), true, -1.0, true)
			ci.draw_arc(c + Vector2(0, -0.02) * r, r * 0.3, 0.0, TAU, 24, OUTLINE, w, true)
			ci.draw_line(c + Vector2(-0.4, -0.5) * r, c + Vector2(-0.38, 0.5) * r, Color(1, 1, 1, 0.55), r * 0.07, true)
		"tissue":
			var blob := Shapes.smooth_closed(PackedVector2Array([
				c + Vector2(-0.7, -0.1) * r, c + Vector2(-0.45, -0.6) * r, c + Vector2(0.0, -0.45) * r, c + Vector2(0.5, -0.65) * r,
				c + Vector2(0.75, -0.05) * r, c + Vector2(0.45, 0.55) * r, c + Vector2(-0.05, 0.4) * r, c + Vector2(-0.5, 0.6) * r]), 6)
			_poly(ci, blob, Color.WHITE, w)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.4, -0.2) * r, c + Vector2(-0.1, 0.05) * r, c + Vector2(0.25, -0.2) * r]), GREY, r * 0.05, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.2, 0.3) * r, c + Vector2(0.2, 0.1) * r, c + Vector2(0.45, 0.3) * r]), GREY, r * 0.05, true)


static func draw_bin(ci: CanvasItem, bin_id: String, color: Color, c: Vector2, r: float) -> void:
	var w := maxf(2.0, r * 0.04)
	_poly(ci, PackedVector2Array([c + Vector2(-0.62, -0.45) * r, c + Vector2(0.62, -0.45) * r, c + Vector2(0.48, 0.92) * r, c + Vector2(-0.48, 0.92) * r]), color, w)
	_rect(ci, c, r, -0.74, -0.85, 0.74, -0.42, color.darkened(0.2), 0.12)  # the lid
	_rect(ci, c, r, -0.18, -1.0, 0.18, -0.82, color.darkened(0.2), 0.08)  # its handle
	var mid := c + Vector2(0, 0.22) * r
	match bin_id:
		"recycling":
			Glyphs.draw(ci, "replay", mid, r * 0.8, Color.WHITE)
		"food":
			_poly(ci, Shapes.ellipse(mid, r * 0.32, r * 0.16, -0.6), Color.WHITE, 0.0001)
			ci.draw_line(mid + Vector2(-0.2, 0.16) * r, mid + Vector2(0.28, -0.2) * r, color, r * 0.05, true)
		_:
			# a tied-up rubbish bag
			ci.draw_circle(mid + Vector2(0, 0.06) * r, r * 0.3, Color.WHITE, true, -1.0, true)
			ci.draw_colored_polygon(PackedVector2Array([mid + Vector2(-0.1, -0.2) * r, mid + Vector2(0.1, -0.2) * r, mid + Vector2(0.16, -0.42) * r, mid + Vector2(0.0, -0.3) * r, mid + Vector2(-0.16, -0.42) * r]), Color.WHITE)
