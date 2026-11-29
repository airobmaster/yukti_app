class_name FoodPictures
extends RefCounted
## Flat vector pictures for "Eat Your Vegetables": ten fruits and vegetables
## and the plate they are placed on. Drawn in code like the rest of the art
## (placeholder style that an illustrator can replace). `r` is the half-size.

const OUTLINE := Color("#5C3BA6")
const ITEM_IDS := ["broccoli", "cucumber", "tomato", "strawberry", "carrot", "orange", "banana", "sweetcorn", "aubergine", "plum"]
const LEAF := Color("#4FA83D")
const STEM := Color("#7A4A2A")


## One fruit or vegetable.
class FoodPicture extends Control:
	var kind: String = ""

	func _init(food_id: String = "") -> void:
		kind = food_id
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(80, 80)

	func show_food(food_id: String) -> void:
		kind = food_id
		queue_redraw()

	func _draw() -> void:
		FoodPictures.draw_food(self, kind, size / 2.0, minf(size.x, size.y) / 2.0 * 0.9)


## The plate. Foods are put on it one at a time, around the middle.
class PlatePicture extends Control:
	const SLOTS := 5
	var foods: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(200, 200)

	func add_food(food_id: String) -> void:
		foods.append(food_id)
		queue_redraw()

	func clear_foods() -> void:
		foods.clear()
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 * 0.95
		draw_circle(c + Vector2(0, r * 0.06), r, Color(0, 0, 0, 0.1), true, -1.0, true)  # shadow
		draw_circle(c, r, Color.WHITE, true, -1.0, true)
		draw_arc(c, r, 0.0, TAU, 48, FoodPictures.OUTLINE, maxf(3.0, r * 0.03), true)
		draw_arc(c, r * 0.72, 0.0, TAU, 48, Color("#D9D2E8"), maxf(2.0, r * 0.025), true)
		for i in foods.size():
			var angle := -PI / 2.0 + TAU * float(i) / float(SLOTS)
			FoodPictures.draw_food(self, str(foods[i]), c + Vector2(cos(angle), sin(angle)) * r * 0.5, r * 0.3)


static func _poly(ci: CanvasItem, points: PackedVector2Array, fill: Color, line_width: float) -> void:
	ci.draw_colored_polygon(points, fill)
	var outline := points.duplicate()
	outline.append(points[0])
	ci.draw_polyline(outline, OUTLINE, line_width, true)  # also smooths the edge (no MSAA in Compatibility)


static func _circle(ci: CanvasItem, c: Vector2, radius: float, fill: Color, line_width: float) -> void:
	ci.draw_circle(c, radius, fill, true, -1.0, true)
	ci.draw_arc(c, radius, 0.0, TAU, 28, OUTLINE, line_width, true)


static func _turn(points: PackedVector2Array, around: Vector2, angle: float) -> PackedVector2Array:
	var turned := PackedVector2Array()
	for point in points:
		turned.append(around + (point - around).rotated(angle))
	return turned


static func draw_food(ci: CanvasItem, food_id: String, c: Vector2, r: float) -> void:
	var w := maxf(2.0, r * 0.045)
	match food_id:
		"broccoli":
			_poly(ci, Shapes.rounded_rect(Rect2(c + Vector2(-0.2, 0.05) * r, Vector2(0.4, 0.85) * r), r * 0.1), Color("#9CD67A"), w)
			for bump in [[-0.42, -0.02, 0.38], [0.42, -0.02, 0.38], [0.0, -0.5, 0.45], [0.0, 0.0, 0.4]]:
				_circle(ci, c + Vector2(bump[0], bump[1]) * r, bump[2] * r, Color("#2F8F3A"), w)
		"cucumber":
			var body := _turn(Shapes.rounded_rect(Rect2(c + Vector2(-0.95, -0.3) * r, Vector2(1.9, 0.6) * r), r * 0.3), c, -0.5)
			_poly(ci, body, Color("#4FA83D"), w)
			for dot in [Vector2(-0.5, -0.1), Vector2(-0.1, 0.1), Vector2(0.3, -0.1), Vector2(0.6, 0.1)]:
				ci.draw_circle(c + (dot * r).rotated(-0.5), r * 0.05, Color("#9CD67A"), true, -1.0, true)
		"tomato":
			_circle(ci, c + Vector2(0, 0.1) * r, r * 0.78, Color("#E8453C"), w)
			_poly(ci, Shapes.star(c + Vector2(0, -0.62) * r, r * 0.3, r * 0.1), LEAF, w)
			ci.draw_arc(c + Vector2(0, 0.1) * r, r * 0.55, PI * 1.1, PI * 1.4, 8, Color(1, 1, 1, 0.6), r * 0.08, true)
		"strawberry":
			var berry := Shapes.smooth_closed(PackedVector2Array([
				c + Vector2(-0.68, -0.5) * r, c + Vector2(0.0, -0.65) * r, c + Vector2(0.68, -0.5) * r,
				c + Vector2(0.5, 0.25) * r, c + Vector2(0.0, 0.92) * r, c + Vector2(-0.5, 0.25) * r]), 6)
			_poly(ci, berry, Color("#E8453C"), w)
			_poly(ci, Shapes.star(c + Vector2(0, -0.66) * r, r * 0.34, r * 0.12), LEAF, w)
			for seed_at in [Vector2(-0.3, -0.2), Vector2(0.3, -0.2), Vector2(0.0, 0.05), Vector2(-0.2, 0.4), Vector2(0.2, 0.4)]:
				ci.draw_circle(c + seed_at * r, r * 0.05, Color("#FDD835"), true, -1.0, true)
		"carrot":
			for leaf in [-0.35, 0.0, 0.35]:
				_poly(ci, Shapes.ellipse(c + Vector2(leaf * 0.5, -0.78) * r, r * 0.12, r * 0.28, leaf), LEAF, w)
			_poly(ci, Shapes.smooth_closed(PackedVector2Array([c + Vector2(-0.34, -0.6) * r, c + Vector2(0.34, -0.6) * r, c + Vector2(0.0, 0.95) * r]), 6), Color("#F58B25"), w)
			for y in [-0.25, 0.1, 0.4]:
				ci.draw_line(c + Vector2(-0.14, y) * r, c + Vector2(0.14, y) * r, Color("#C86A10"), r * 0.05, true)
		"orange":
			_circle(ci, c + Vector2(0, 0.05) * r, r * 0.78, Color("#F58B25"), w)
			_poly(ci, Shapes.ellipse(c + Vector2(0.2, -0.72) * r, r * 0.22, r * 0.1, -0.4), LEAF, w)
			ci.draw_arc(c + Vector2(0, 0.05) * r, r * 0.55, PI * 1.1, PI * 1.4, 8, Color(1, 1, 1, 0.55), r * 0.08, true)
		"banana":
			var crescent := PackedVector2Array()
			var centre := c + Vector2(0.0, -0.35) * r
			for i in 13:
				var t := float(i) / 12.0
				var a := deg_to_rad(25.0 + 130.0 * t)
				crescent.append(centre + Vector2(cos(a), sin(a)) * r * 1.15)
			for i in 13:
				var t := 1.0 - float(i) / 12.0
				var a := deg_to_rad(25.0 + 130.0 * t)
				crescent.append(centre + Vector2(cos(a), sin(a)) * r * (1.15 - 0.5 * sin(t * PI)))
			_poly(ci, crescent, Color("#FDD835"), w)
			ci.draw_circle(centre + Vector2(cos(deg_to_rad(25.0)), sin(deg_to_rad(25.0))) * r * 1.15, r * 0.08, STEM, true, -1.0, true)
		"sweetcorn":
			for side in [-1.0, 1.0]:
				_poly(ci, PackedVector2Array([c + Vector2(0, 0.9) * r, c + Vector2(side * 0.55, 0.1) * r, c + Vector2(side * 0.1, 0.35) * r]), Color("#7CC24F"), w)
			_poly(ci, Shapes.ellipse(c + Vector2(0, -0.2) * r, r * 0.34, r * 0.72), Color("#FDD835"), w)
			for row in 5:
				for col in 3:
					ci.draw_circle(c + Vector2(-0.16 + 0.16 * float(col), -0.62 + 0.24 * float(row)) * r, r * 0.05, Color("#E0A800"), true, -1.0, true)
		"aubergine":
			_poly(ci, Shapes.ellipse(c + Vector2(0.05, 0.12) * r, r * 0.5, r * 0.78, 0.5), Color("#7B4FB5"), w)
			_poly(ci, Shapes.star(c + Vector2(-0.3, -0.62) * r, r * 0.32, r * 0.12), LEAF, w)
			ci.draw_arc(c + Vector2(0.05, 0.12) * r, r * 0.38, PI * 0.15, PI * 0.5, 8, Color(1, 1, 1, 0.45), r * 0.08, true)
		"plum":
			_circle(ci, c + Vector2(0, 0.1) * r, r * 0.76, Color("#6A3D9A"), w)
			ci.draw_line(c + Vector2(0, -0.66) * r, c + Vector2(0.08, -0.92) * r, STEM, r * 0.09, true)
			ci.draw_arc(c + Vector2(0, 0.1) * r, r * 0.54, PI * 1.1, PI * 1.4, 8, Color(1, 1, 1, 0.5), r * 0.08, true)
