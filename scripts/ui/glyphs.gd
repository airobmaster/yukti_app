class_name Glyphs
extends RefCounted
## Small vector pictures for buttons, so children who cannot read yet can tell
## what a button does, and a picture for each "Ask Yukti Why?" topic.
## Everything is drawn in code on whatever CanvasItem is passed in.

const ACTIONS := ["play", "back", "book", "replay", "tick", "star", "close", "speaker", "speech", "list", "next", "lock"]
const TOPICS := [
	"handwashing", "washing_body_hair", "balanced_diet", "fruit_vegetables", "hydration",
	"teeth", "sleep", "physical_activity", "germs", "vaccines", "recycling", "tidy",
]

const SKIN := Color("#F7A26B")
const WATER := Color("#5AB6F0")
const GREY := Color("#9AA9B6")


## Draw `kind` centred on `c`, about `size` pixels across. Actions are drawn in
## `color`; topic pictures ("topic:<id>") use their own colours.
static func draw(ci: CanvasItem, kind: String, c: Vector2, size: float, color: Color) -> void:
	var r := size / 2.0
	if kind.begins_with("topic:"):
		_topic(ci, kind.trim_prefix("topic:"), c, r)
		return
	match kind:
		"play":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.6, -r), c + Vector2(r * 0.95, 0), c + Vector2(-r * 0.6, r)]), color)
		"back":
			ci.draw_line(c + Vector2(-r * 0.7, 0), c + Vector2(r, 0), color, r * 0.42, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(r * 0.2, -r * 0.85), c + Vector2(-r * 0.8, 0), c + Vector2(r * 0.2, r * 0.85)]), color, r * 0.42, true)
		"book":
			for side in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([
					c + Vector2(side * r * 0.06, -r * 0.55), c + Vector2(side * r * 1.0, -r * 0.8),
					c + Vector2(side * r * 1.0, r * 0.7), c + Vector2(side * r * 0.06, r * 0.9)]), color)
		"replay":
			var end_angle := PI * 2.05
			ci.draw_arc(c, r * 0.7, PI * 0.45, end_angle, 28, color, r * 0.32, true)
			var tip := c + Vector2(cos(end_angle), sin(end_angle)) * r * 0.7
			var tangent := Vector2(-sin(end_angle), cos(end_angle))
			var normal := Vector2(cos(end_angle), sin(end_angle))
			ci.draw_colored_polygon(PackedVector2Array([tip + tangent * r * 0.65, tip - tangent * r * 0.1 + normal * r * 0.55, tip - tangent * r * 0.1 - normal * r * 0.55]), color)
		"tick":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.85, r * 0.05), c + Vector2(-r * 0.3, r * 0.6), c + Vector2(r * 0.9, -r * 0.6)]), color, r * 0.45, true)
		"star":
			ci.draw_colored_polygon(Shapes.star(c, r, r * 0.42), color)
		"close":
			ci.draw_line(c + Vector2(-r * 0.7, -r * 0.7), c + Vector2(r * 0.7, r * 0.7), color, r * 0.4, true)
			ci.draw_line(c + Vector2(-r * 0.7, r * 0.7), c + Vector2(r * 0.7, -r * 0.7), color, r * 0.4, true)
		"speech":
			ci.draw_colored_polygon(Shapes.rounded_rect(Rect2(c + Vector2(-r, -r * 0.85), Vector2(r * 2.0, r * 1.45)), r * 0.45), color)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.5, r * 0.5), c + Vector2(-r * 0.7, r * 1.0), c + Vector2(0, r * 0.5)]), color)
		"list":
			for y in [-0.6, 0.0, 0.6]:
				ci.draw_circle(c + Vector2(-r * 0.75, r * y), r * 0.14, color, true, -1.0, true)
				ci.draw_line(c + Vector2(-r * 0.35, r * y), c + Vector2(r * 0.9, r * y), color, r * 0.28, true)
		"next":
			ci.draw_line(c + Vector2(-r, 0), c + Vector2(r * 0.7, 0), color, r * 0.42, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.2, -r * 0.85), c + Vector2(r * 0.8, 0), c + Vector2(-r * 0.2, r * 0.85)]), color, r * 0.42, true)
		"lock":
			ci.draw_arc(c + Vector2(0, -r * 0.2), r * 0.5, PI, TAU, 14, color, r * 0.26, true)
			ci.draw_colored_polygon(Shapes.rounded_rect(Rect2(c + Vector2(-r * 0.75, -r * 0.2), Vector2(r * 1.5, r * 1.1)), r * 0.2), color)
		"speaker":
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r, -r * 0.35), c + Vector2(-r * 0.4, -r * 0.35), c + Vector2(r * 0.15, -r * 0.85),
				c + Vector2(r * 0.15, r * 0.85), c + Vector2(-r * 0.4, r * 0.35), c + Vector2(-r, r * 0.35)]), color)
			ci.draw_arc(c + Vector2(r * 0.15, 0), r * 0.55, -0.75, 0.75, 10, color, r * 0.2, true)
			ci.draw_arc(c + Vector2(r * 0.15, 0), r * 0.95, -0.75, 0.75, 12, color, r * 0.2, true)


static func _topic(ci: CanvasItem, topic: String, c: Vector2, r: float) -> void:
	match topic:
		"handwashing":
			ci.draw_colored_polygon(Shapes.rounded_rect(Rect2(c + Vector2(-r * 0.5, -r * 0.1), Vector2(r * 0.9, r * 0.85)), r * 0.3), SKIN)
			for i in 4:
				var x := -r * 0.38 + float(i) * r * 0.26
				ci.draw_line(c + Vector2(x, -r * 0.05), c + Vector2(x, -r * (0.65 + 0.1 * float(i % 3))), SKIN, r * 0.22, true)
			ci.draw_colored_polygon(Shapes.ellipse(c + Vector2(r * 0.62, -r * 0.45), r * 0.17, r * 0.26), WATER)
		"washing_body_hair":
			ci.draw_circle(c + Vector2(0, -r * 0.45), r * 0.42, GREY, true, -1.0, true)
			ci.draw_line(c + Vector2(r * 0.3, -r * 0.7), c + Vector2(r * 0.8, -r * 0.95), GREY, r * 0.18, true)
			for x in [-0.3, 0.0, 0.3]:
				ci.draw_colored_polygon(Shapes.ellipse(c + Vector2(r * x, r * 0.3 + r * 0.25 * absf(x)), r * 0.09, r * 0.17), WATER)
		"balanced_diet":
			ci.draw_circle(c, r * 0.9, Color("#FFFFFF"), true, -1.0, true)
			ci.draw_arc(c, r * 0.9, 0.0, TAU, 28, GREY, r * 0.12, true)
			_sector(ci, c, r * 0.68, -PI / 2.0, PI * 0.1, Color("#5DBB63"))
			_sector(ci, c, r * 0.68, PI * 0.1, PI * 0.75, Color("#F5AB5F"))
			_sector(ci, c, r * 0.68, PI * 0.75, PI * 1.5, Color("#F9527F"))
		"fruit_vegetables":
			ci.draw_circle(c + Vector2(0, r * 0.15), r * 0.68, Color("#E8453C"), true, -1.0, true)
			ci.draw_line(c + Vector2(0, -r * 0.5), c + Vector2(r * 0.05, -r * 0.85), Color("#7A4A2A"), r * 0.14, true)
			ci.draw_colored_polygon(Shapes.ellipse(c + Vector2(r * 0.3, -r * 0.7), r * 0.3, r * 0.14, -0.4), Color("#4FA83D"))
		"hydration":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.85), c + Vector2(r * 0.55, -r * 0.85), c + Vector2(r * 0.4, r * 0.85), c + Vector2(-r * 0.4, r * 0.85)]), Color("#D8EEF9"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.5, -r * 0.1), c + Vector2(r * 0.5, -r * 0.1), c + Vector2(r * 0.4, r * 0.85), c + Vector2(-r * 0.4, r * 0.85)]), WATER)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.85), c + Vector2(-r * 0.4, r * 0.85), c + Vector2(r * 0.4, r * 0.85), c + Vector2(r * 0.55, -r * 0.85)]), GREY, r * 0.1, true)
		"teeth":
			var tooth := Shapes.smooth_closed(PackedVector2Array([
				c + Vector2(-0.55, -0.6) * r, c + Vector2(-0.2, -0.82) * r, c + Vector2(0.2, -0.82) * r, c + Vector2(0.55, -0.6) * r,
				c + Vector2(0.55, -0.05) * r, c + Vector2(0.38, 0.85) * r, c + Vector2(0.15, 0.3) * r,
				c + Vector2(-0.15, 0.3) * r, c + Vector2(-0.38, 0.85) * r, c + Vector2(-0.55, -0.05) * r]), 5)
			ci.draw_colored_polygon(tooth, Color("#FFFFFF"))
			ci.draw_polyline(tooth + PackedVector2Array([tooth[0]]), GREY, r * 0.1, true)
		"sleep":
			ci.draw_circle(c + Vector2(-r * 0.1, 0), r * 0.7, Color("#FDC90A"), true, -1.0, true)
			ci.draw_circle(c + Vector2(r * 0.25, -r * 0.15), r * 0.6, Color("#FFFFFF"), true, -1.0, true)
			ci.draw_colored_polygon(Shapes.star(c + Vector2(r * 0.5, -r * 0.55), r * 0.2, r * 0.08), Color("#FDC90A"))
			ci.draw_colored_polygon(Shapes.star(c + Vector2(r * 0.6, r * 0.25), r * 0.14, r * 0.06), Color("#FDC90A"))
		"physical_activity":
			ci.draw_circle(c, r * 0.8, Color("#F58B25"), true, -1.0, true)
			ci.draw_arc(c + Vector2(-r * 0.75, 0), r * 0.75, -0.9, 0.9, 12, Color("#FFFFFF"), r * 0.1, true)
			ci.draw_arc(c + Vector2(r * 0.75, 0), r * 0.75, PI - 0.9, PI + 0.9, 12, Color("#FFFFFF"), r * 0.1, true)
			ci.draw_line(c + Vector2(0, -r * 0.8), c + Vector2(0, r * 0.8), Color("#FFFFFF"), r * 0.1, true)
		"germs":
			# a small, friendly blob (not a scary one)
			for i in 8:
				var a := TAU * float(i) / 8.0
				var dir := Vector2(cos(a), sin(a))
				ci.draw_line(c + dir * r * 0.5, c + dir * r * 0.78, Color("#7AC74F"), r * 0.1, true)
				ci.draw_circle(c + dir * r * 0.82, r * 0.1, Color("#7AC74F"), true, -1.0, true)
			ci.draw_circle(c, r * 0.55, Color("#7AC74F"), true, -1.0, true)
			ci.draw_circle(c + Vector2(-r * 0.2, -r * 0.1), r * 0.1, Color("#FFFFFF"), true, -1.0, true)
			ci.draw_circle(c + Vector2(r * 0.2, -r * 0.1), r * 0.1, Color("#FFFFFF"), true, -1.0, true)
			ci.draw_arc(c + Vector2(0, r * 0.08), r * 0.22, 0.3, PI - 0.3, 8, Color("#FFFFFF"), r * 0.07, true)
		"tidy":
			ci.draw_colored_polygon(Shapes.rounded_rect(Rect2(c + Vector2(-0.8, -0.05) * r, Vector2(1.6, 0.85) * r), r * 0.1), Color("#B9824F"))
			ci.draw_colored_polygon(Shapes.rounded_rect(Rect2(c + Vector2(-0.9, -0.4) * r, Vector2(1.8, 0.38) * r), r * 0.1), Color("#8F5F33"))
			ci.draw_colored_polygon(Shapes.star(c + Vector2(0, 0.38) * r, r * 0.28, r * 0.12), Color("#FDC90A"))
		"recycling":
			Glyphs.draw(ci, "replay", c, r * 1.7, Color("#3F9E4F"))
		"vaccines":
			# a shield: protection (no needles)
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -0.9) * r, c + Vector2(0.75, -0.6) * r, c + Vector2(0.65, 0.3) * r,
				c + Vector2(0, 0.9) * r, c + Vector2(-0.65, 0.3) * r, c + Vector2(-0.75, -0.6) * r]), Color("#5A91C5"))
			ci.draw_colored_polygon(Shapes.star(c + Vector2(0, -0.02) * r, r * 0.38, r * 0.16), Color("#FFFFFF"))
		_:
			var font := UiKit.font()
			if font == null:
				font = ThemeDB.fallback_font
			var text_size := font.get_string_size("?", HORIZONTAL_ALIGNMENT_CENTER, -1, int(r * 1.8))
			ci.draw_string(font, c + Vector2(-text_size.x / 2.0, text_size.y * 0.3), "?", HORIZONTAL_ALIGNMENT_CENTER, -1, int(r * 1.8), UiKit.COLOR_PRIMARY)


static func _sector(ci: CanvasItem, c: Vector2, radius: float, from_angle: float, to_angle: float, color: Color) -> void:
	var points := PackedVector2Array([c])
	var steps := 10
	for i in steps + 1:
		var a := lerpf(from_angle, to_angle, float(i) / float(steps))
		points.append(c + Vector2(cos(a), sin(a)) * radius)
	ci.draw_colored_polygon(points, color)
