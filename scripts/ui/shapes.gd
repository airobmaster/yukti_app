class_name Shapes
extends RefCounted
## Small polygon helpers shared by the procedurally drawn art
## (Yukti and the home scene). Pure functions; no state.


static func ellipse(center: Vector2, rx: float, ry: float, rot: float = 0.0, n: int = 40) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return points


## Closed smooth curve through the control points (Catmull-Rom spline).
static func smooth_closed(control: PackedVector2Array, steps: int = 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := control.size()
	for i in n:
		var p0 := control[(i - 1 + n) % n]
		var p1 := control[i]
		var p2 := control[(i + 1) % n]
		var p3 := control[(i + 2) % n]
		for s in steps:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(s) / float(steps)))
	return out


static func rounded_rect(rect: Rect2, radius: float, steps: int = 6) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var corners := [
		[Vector2(rect.end.x - r, rect.position.y + r), -PI / 2.0],
		[Vector2(rect.end.x - r, rect.end.y - r), 0.0],
		[Vector2(rect.position.x + r, rect.end.y - r), PI / 2.0],
		[Vector2(rect.position.x + r, rect.position.y + r), PI],
	]
	var points := PackedVector2Array()
	for corner in corners:
		var c: Vector2 = corner[0]
		var start: float = corner[1]
		for s in steps + 1:
			var a := start + (PI / 2.0) * float(s) / float(steps)
			points.append(c + Vector2(cos(a), sin(a)) * r)
	return points


static func star(center: Vector2, outer: float, inner: float, tips: int = 5) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in tips * 2:
		var radius := outer if i % 2 == 0 else inner
		var a := -PI / 2.0 + PI * float(i) / float(tips)
		points.append(center + Vector2(cos(a), sin(a)) * radius)
	return points
