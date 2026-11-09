class_name ProgressDots
extends Control
## A row of dots (or stars) showing how far through something a child is.
## No numbers and no time: it only ever fills up.

var count: int = 0
var filled: int = 0
var shape: String = "dot"  # "dot" or "star"


func _init(total: int = 1, shape_kind: String = "dot") -> void:
	count = total
	shape = shape_kind
	custom_minimum_size = Vector2(float(total) * (34.0 if shape == "dot" else 46.0), 44.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_filled(amount: int) -> void:
	filled = clampi(amount, 0, count)
	queue_redraw()


func _draw() -> void:
	if count <= 0:
		return
	var step := size.x / float(count)
	for i in count:
		var c := Vector2(step * (float(i) + 0.5), size.y / 2.0)
		var on := i < filled
		if shape == "star":
			var points := Shapes.star(c, 19.0, 8.0)
			draw_colored_polygon(points, Color("#FDC90A") if on else Color("#E6DFD0"))
			var outline := points.duplicate()
			outline.append(points[0])
			draw_polyline(outline, UiKit.COLOR_PRIMARY if on else Color("#C9C0AE"), 3.0, true)
		else:
			draw_circle(c, 11.0, UiKit.COLOR_PRIMARY if on else Color(1, 1, 1, 0.9), true, -1.0, true)
			draw_arc(c, 11.0, 0.0, TAU, 20, UiKit.COLOR_PRIMARY, 3.0, true)
