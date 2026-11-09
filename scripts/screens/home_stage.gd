class_name HomeStage
extends Control
## The illustrated home, drawn in code as flat vector shapes (placeholder art
## that a real illustrator can replace). Coordinates are a fixed 1280 x 720
## "stage"; the Home screen centres the stage and draws the wall and floor
## out to the screen edges, so any landscape shape works.

const SIZE := Vector2(1280, 720)
const HORIZON := 470.0

const WALL := Color("#FFEBC8")
const FLOOR := Color("#E9B77A")
const FLOOR_DARK := Color("#D9A468")
const BASEBOARD := Color("#FFFFFF")
const WOOD := Color("#B9824F")
const OUTLINE := Color("#5C3BA6")

## Tappable objects. The ids must match activities in data/content/activities.json.
const HOTSPOTS := [
	{"id": "clean_room", "rect": Rect2(80, 490, 220, 150)},
	{"id": "eat_vegetables", "rect": Rect2(320, 480, 220, 160)},
	{"id": "brush_teeth", "rect": Rect2(790, 258, 140, 124)},
	{"id": "wash_hands", "rect": Rect2(760, 440, 260, 190)},
	{"id": "sort_waste", "rect": Rect2(1030, 500, 190, 140)},
]

## Activity ids that get a small star badge on their object.
var completed: Dictionary = {}:
	set(value):
		completed = value
		queue_redraw()


## Wall, floor and baseboard out to the edges of `area`, aligned to a stage centred in it.
static func draw_backdrop(canvas: CanvasItem, area: Vector2) -> void:
	var horizon := (area.y - SIZE.y) / 2.0 + HORIZON
	canvas.draw_rect(Rect2(0, 0, area.x, horizon), WALL)
	canvas.draw_rect(Rect2(0, horizon, area.x, area.y - horizon), FLOOR)
	canvas.draw_rect(Rect2(0, horizon - 16, area.x, 16), BASEBOARD)
	for i in 8:
		var y := horizon + 20.0 + float(i) * 34.0
		if y < area.y:
			canvas.draw_line(Vector2(0, y), Vector2(area.x, y), FLOOR_DARK, 2.0)


func _poly(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, color, 1.6, true)


func _box(rect: Rect2, color: Color, radius: float = 12.0) -> void:
	_poly(Shapes.rounded_rect(rect, radius), color)


func _draw() -> void:
	_draw_wall_decor()
	_draw_rug()
	_draw_toy_box()
	_draw_table()
	_draw_sink()
	_draw_bins()
	for spot in HOTSPOTS:
		if completed.has(spot.id):
			var rect: Rect2 = spot.rect
			var c := Vector2(rect.end.x - 18.0, rect.position.y + 8.0)
			_poly(Shapes.star(c, 26.0, 11.0), Color("#FDC90A"))
			draw_polyline(_closed(Shapes.star(c, 26.0, 11.0)), OUTLINE, 3.0, true)


func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var out := points.duplicate()
	out.append(points[0])
	return out


func _draw_wall_decor() -> void:
	# window
	_box(Rect2(60, 175, 160, 125), Color.WHITE, 16.0)
	_box(Rect2(70, 185, 140, 105), Color("#BFE6F5"), 10.0)
	draw_line(Vector2(140, 185), Vector2(140, 290), Color.WHITE, 8.0)
	draw_line(Vector2(70, 237), Vector2(210, 237), Color.WHITE, 8.0)
	draw_circle(Vector2(100, 212), 15.0, Color("#FDC90A"), true, -1.0, true)
	for dx in [0.0, 20.0, 40.0]:
		draw_circle(Vector2(165.0 + dx * 0.7, 270.0 - (7.0 if dx == 20.0 else 0.0)), 11.0, Color.WHITE, true, -1.0, true)
	# mirror
	_box(Rect2(800, 150, 170, 170), Color.WHITE, 22.0)
	_box(Rect2(810, 160, 150, 150), Color("#CFE9F6"), 14.0)
	_poly(Shapes.star(Vector2(930, 190), 12.0, 5.0), Color.WHITE)
	# shelf with the toothbrush cup
	_box(Rect2(790, 350, 190, 12), WOOD, 5.0)
	draw_line(Vector2(846, 316), Vector2(836, 274), Color("#F9527F"), 8.0, true)
	draw_line(Vector2(868, 316), Vector2(878, 276), Color("#14B8B0"), 8.0, true)
	draw_line(Vector2(836, 274), Vector2(834, 262), Color.WHITE, 8.0, true)
	draw_line(Vector2(878, 276), Vector2(880, 264), Color.WHITE, 8.0, true)
	_box(Rect2(836, 314, 44, 38), Color("#814BAB"), 10.0)
	# clock
	draw_circle(Vector2(1120, 262), 40.0, Color.WHITE, true, -1.0, true)
	draw_arc(Vector2(1120, 262), 40.0, 0.0, TAU, 40, OUTLINE, 5.0, true)
	draw_line(Vector2(1120, 262), Vector2(1120, 237), OUTLINE, 5.0, true)
	draw_line(Vector2(1120, 262), Vector2(1138, 270), OUTLINE, 5.0, true)


func _draw_rug() -> void:
	_poly(Shapes.ellipse(Vector2(650, 632), 180.0, 40.0), Color("#E4D6F7"))


func _draw_toy_box() -> void:
	_box(Rect2(100, 548, 150, 82), Color("#F5AB5F"), 12.0)
	_box(Rect2(92, 530, 166, 26), Color("#E08F3C"), 10.0)
	_poly(Shapes.star(Vector2(175, 592), 20.0, 8.0), Color("#FDC90A"))
	# toys on and around the box
	_box(Rect2(120, 498, 34, 34), Color("#F9527F"), 6.0)
	_box(Rect2(160, 508, 30, 26), Color("#5A91C5"), 6.0)
	draw_circle(Vector2(214, 520), 16.0, Color("#14B8B0"), true, -1.0, true)
	_box(Rect2(262, 596, 34, 34), Color("#FDC90A"), 6.0)
	draw_circle(Vector2(282, 622), 0.0, Color.WHITE)
	draw_circle(Vector2(272, 636), 12.0, Color("#F9527F"), true, -1.0, true)


func _draw_table() -> void:
	_box(Rect2(330, 545, 200, 18), WOOD, 8.0)
	_box(Rect2(344, 560, 14, 74), WOOD, 4.0)
	_box(Rect2(502, 560, 14, 74), WOOD, 4.0)
	_poly(Shapes.ellipse(Vector2(430, 542), 66.0, 12.0), Color.WHITE)
	# broccoli, tomato, carrot
	_box(Rect2(398, 526, 10, 16), Color("#6DBE45"), 3.0)
	for offset in [Vector2(-8, -8), Vector2(6, -10), Vector2(-1, -16)]:
		draw_circle(Vector2(403, 526) + offset, 11.0, Color("#4FA83D"), true, -1.0, true)
	draw_circle(Vector2(440, 530), 14.0, Color("#E8453C"), true, -1.0, true)
	_poly(Shapes.star(Vector2(440, 519), 6.0, 2.5), Color("#4FA83D"))
	_poly(PackedVector2Array([Vector2(466, 536), Vector2(500, 528), Vector2(466, 522)]), Color("#F58B25"))


func _draw_sink() -> void:
	_box(Rect2(770, 518, 230, 114), Color("#E8F1F7"), 10.0)
	draw_line(Vector2(885, 524), Vector2(885, 626), Color("#C8D6E0"), 3.0)
	_box(Rect2(760, 498, 250, 24), Color("#B8C4CE"), 10.0)
	_poly(Shapes.ellipse(Vector2(885, 500), 72.0, 10.0), Color("#8FA3B3"))
	# tap
	_box(Rect2(880, 452, 12, 46), Color("#9AA9B6"), 4.0)
	draw_line(Vector2(886, 456), Vector2(858, 456), Color("#9AA9B6"), 12.0, true)
	draw_circle(Vector2(858, 456), 6.0, Color("#9AA9B6"), true, -1.0, true)
	# soap
	_box(Rect2(950, 464, 28, 36), Color("#F9527F"), 8.0)
	_box(Rect2(960, 450, 8, 16), Color("#F9527F"), 3.0)


func _draw_bins() -> void:
	var colors := [Color("#5DBB63"), Color("#5A91C5"), Color("#FDC90A")]
	for i in 3:
		var x := 1040.0 + float(i) * 62.0
		_box(Rect2(x, 536, 52, 94), colors[i], 8.0)
		_box(Rect2(x - 4, 524, 60, 18), (colors[i] as Color).darkened(0.18), 6.0)
		_poly(Shapes.star(Vector2(x + 26, 586), 12.0, 5.0), Color(1, 1, 1, 0.85))
