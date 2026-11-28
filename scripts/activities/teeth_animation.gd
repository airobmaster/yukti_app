class_name TeethAnimation
extends StepAnimation
## The toothbrushing pictures: one looping vector animation per step. A
## friendly cartoon tooth, shown from the side, makes clear WHICH surface is
## being brushed (outside, inside, the chewing top, the gums). See
## StepAnimation for how pictures work.

const STEP_IDS := ["ready", "paste", "inside", "outside", "chewing", "gums", "timer", "spit", "clean"]

const TOOTH := Color("#FFFFFF")
const TOOTH_EDGE := Color("#C9D6E0")
const TOOTH_SIDE := Color("#EEF3F7")
const GUM := Color("#F58FA0")
const GUM_DARK := Color("#E26B82")
const MOUTH := Color("#8E2B3A")
const LIPS := Color("#F27A8C")
const TONGUE := Color("#F27A8C")
const BRISTLE := Color("#5A91C5")
const PLAQUE := Color("#E5CE7A")
const TUBE := Color("#F9527F")
const PEA := Color("#6DBE45")
const SINK := Color("#B8C4CE")
const EYE := Color("#2B100C")
const ALERT := Color("#E8453C")

## The crown (the part you see) of a tooth, seen from the side, in stage units.
const CROWN := [
	Vector2(312, 340), Vector2(306, 250), Vector2(326, 196), Vector2(372, 176), Vector2(400, 206),
	Vector2(428, 176), Vector2(474, 196), Vector2(494, 250), Vector2(488, 340),
]


func step_ids() -> Array:
	return STEP_IDS


## How much each picture is enlarged on the big card (about its bottom-centre).
const ZOOM := {
	"ready": 1.2, "paste": 1.2, "inside": 1.3, "outside": 1.3, "chewing": 1.3, "gums": 1.3,
	"timer": 1.1, "spit": 1.1, "clean": 1.0,
}


## Small picture cards show the whole scene, so they are not enlarged.
func _zoom() -> float:
	return 1.0 if preview else float(ZOOM.get(step, 1.0))


func _main_frame() -> Vector2:
	return Vector2(0.95, 0.9)


func _thumb_frame() -> Vector2:
	return Vector2(0.8, 0.8)


func _draw_step() -> void:
	match step:
		"paste":
			_scene_paste()
		"inside", "outside", "chewing", "gums":
			_scene_tooth(step)
		"timer":
			_scene_timer()
		"spit":
			_scene_spit()
		"clean":
			_scene_clean()
		_:
			_scene_ready()


# --------------------------------------------------------------------- scenes

func _scene_ready() -> void:
	var bob := sin(_time() * 2.0) * 4.0
	_tube(Vector2(470, 262 + bob), 0.9, 1.0)
	_brush(Vector2(360, 372 + bob), 0.0, false, 1.0)


func _scene_paste() -> void:
	var t := _time()
	var phase := clampf(fposmod(t, 3.2) / 2.2, 0.0, 1.0)  # squeeze, then hold
	_brush(Vector2(400, 372), 0.0, false, 1.0)
	_tube(Vector2(445, 226 - phase * 6.0), 0.41, 1.0)
	# a pea-sized blob of paste on the bristles
	var tip := Vector2(415, 300)
	var blob := Vector2(404, 338)
	_cap(tip, tip.lerp(blob, minf(phase * 1.6, 1.0)), 14.0 * minf(phase * 2.0, 1.0) + 2.0, Color.WHITE)
	_poly(Shapes.ellipse(blob, 28.0 * phase + 4.0, 12.0 * phase + 3.0), Color.WHITE)
	draw_arc(blob, 18.0 * phase + 2.0, PI * 1.1, PI * 1.8, 10, Color("#5AB6F0"), 5.0, true)
	# a real pea beside it, to show how small "pea-sized" is
	draw_line(Vector2(530, 346), Vector2(556, 346), Color("#9AA9B6"), 6.0, true)
	draw_line(Vector2(530, 364), Vector2(556, 364), Color("#9AA9B6"), 6.0, true)
	draw_circle(Vector2(610, 355), 24.0, PEA, true, -1.0, true)
	draw_circle(Vector2(602, 347), 7.0, Color("#A8E08A"), true, -1.0, true)


func _scene_tooth(kind: String) -> void:
	var t := _time()
	var sweep := sin(t * 5.0)
	_neighbours()
	_crown(Vector2(0, 0), 1.0, TOOTH)
	_plaque(kind, t)
	_surface_glow(kind)
	_gum()
	_tooth_face(t)
	var pos := Vector2.ZERO
	var rot := 0.0
	var flip := false
	match kind:
		"outside":  # the cheek side (left in this picture), small circles
			pos = Vector2(292 + cos(t * 5.0) * 7.0, 258 + sweep * 46.0)
			rot = PI / 2.0
		"inside":  # the tongue side (right), small circles
			pos = Vector2(508 - cos(t * 5.0) * 7.0, 258 + sweep * 46.0)
			rot = -PI / 2.0
			flip = true
		"chewing":  # the top, back and forth
			pos = Vector2(400 + sweep * 54.0, 158)
			rot = PI
		"gums":  # gently, where the tooth meets the gum
			pos = Vector2(292 + cos(t * 4.0) * 5.0, 330 + sin(t * 4.0) * 9.0)
			rot = PI / 2.0
	_brush(pos, rot, flip, 1.0)


func _scene_timer() -> void:
	var t := _time()
	var p := fposmod(t, 6.0) / 6.0  # one slow turn of the sand
	# the glass
	_poly(PackedVector2Array([Vector2(325, 108), Vector2(475, 108), Vector2(404, 250), Vector2(475, 392), Vector2(325, 392), Vector2(396, 250)]), Color(0.85, 0.93, 0.98))
	# sand: less on top, more below as it falls
	var top := 1.0 - p
	_poly(PackedVector2Array([Vector2(400 - 70.0 * top, 250 - 138.0 * top), Vector2(400 + 70.0 * top, 250 - 138.0 * top), Vector2(404, 250), Vector2(396, 250)]), STAR)
	var bottom := p
	_poly(PackedVector2Array([Vector2(400 - 70.0 * bottom, 392 - 120.0 * bottom * 0.0), Vector2(400 + 70.0 * bottom, 392), Vector2(400 + 12.0 * bottom, 392 - 130.0 * bottom), Vector2(400 - 12.0 * bottom, 392 - 130.0 * bottom)]), STAR)
	draw_line(Vector2(400, 250), Vector2(400, 392 - 130.0 * bottom), STAR, 4.0, true)
	draw_polyline(_closed(PackedVector2Array([Vector2(325, 108), Vector2(475, 108), Vector2(404, 250), Vector2(475, 392), Vector2(325, 392), Vector2(396, 250)])), TOOTH_EDGE, 6.0, true)
	_box(Rect2(300, 88, 200, 26), Color("#B9824F"), 10.0)
	_box(Rect2(300, 386, 200, 26), Color("#B9824F"), 10.0)
	# keep brushing: a small brush scrubbing beside it
	_brush(Vector2(640 + sin(t * 5.0) * 30.0, 330), 0.0, false, 0.55)
	_tooth_mini(Vector2(640, 392), 0.45)


func _scene_spit() -> void:
	var t := _time()
	# a sink
	_box(Rect2(170, 330, 460, 120), SINK, 30.0)
	_poly(Shapes.ellipse(Vector2(400, 338), 190.0, 30.0), SINK.darkened(0.25))
	_poly(Shapes.ellipse(Vector2(400, 342), 22.0, 8.0), SINK.darkened(0.5))
	# a mouth leaning over it, spitting a little foam
	_smile(Vector2(250, 190), 0.5)
	var phase := fposmod(t, 2.0) / 2.0
	var drop := Vector2(300, 215).lerp(Vector2(395, 332), phase)
	drop.y -= sin(phase * PI) * 40.0
	draw_circle(drop, 12.0, Color.WHITE, true, -1.0, true)
	draw_arc(drop, 12.0, 0.0, TAU, 14, FOAM_EDGE, 3.0, true)
	_bubbles(Vector2(400, 330), 50.0, 5, clampf((phase - 0.7) * 4.0, 0.0, 1.0))
	# "don't rinse": a glass of water with a no-sign over it
	_poly(PackedVector2Array([Vector2(610, 130), Vector2(690, 130), Vector2(678, 250), Vector2(622, 250)]), Color(0.85, 0.93, 0.98))
	_poly(PackedVector2Array([Vector2(614, 170), Vector2(686, 170), Vector2(678, 250), Vector2(622, 250)]), WATER)
	draw_arc(Vector2(650, 190), 78.0, 0.0, TAU, 40, ALERT, 14.0, true)
	draw_line(Vector2(596, 136), Vector2(704, 244), ALERT, 14.0, true)


func _scene_clean() -> void:
	var t := _time()
	_smile(Vector2(400, 270), 1.0)
	for i in 8:
		var a := TAU * float(i) / 8.0 + 0.3
		var radius := 250.0 + 20.0 * float(i % 2)
		var c := Vector2(400, 270) + Vector2(cos(a) * radius, sin(a) * radius * 0.5)
		var pulse := 0.6 + 0.4 * sin(t * 3.0 + float(i))
		_poly(Shapes.star(c, 18.0 * pulse + 6.0, 7.0 * pulse + 3.0), STAR)
	# a glint on a tooth
	var glint := 0.5 + 0.5 * sin(t * 4.0)
	_poly(Shapes.star(Vector2(352, 190), 16.0 * glint + 4.0, 3.0, 4), Color("#8FD0F2"))


# ------------------------------------------------------------- drawing parts

## The crown of a tooth, moved/scaled about its base.
func _crown(offset: Vector2, scale_factor: float, fill: Color) -> void:
	var pts := PackedVector2Array()
	for p in CROWN:
		pts.append(Vector2(400, 340) + (p - Vector2(400, 340)) * scale_factor + offset)
	var smooth := Shapes.smooth_closed(pts, 6)
	_poly(smooth, fill)
	draw_polyline(_closed(smooth), TOOTH_EDGE, 4.0, true)


func _neighbours() -> void:
	_crown(Vector2(-220, 4), 0.85, TOOTH_SIDE)
	_crown(Vector2(220, 4), 0.85, TOOTH_SIDE)


func _gum() -> void:
	_box(Rect2(80, 336, 640, 260), GUM, 44.0)
	draw_line(Vector2(120, 346), Vector2(680, 346), GUM_DARK, 6.0, true)


## A small smiling face on the tooth: it likes being brushed.
func _tooth_face(t: float) -> void:
	for side in [-1.0, 1.0]:
		draw_arc(Vector2(400.0 + 30.0 * side, 268), 9.0, PI * 1.05, PI * 1.95, 10, EYE, 5.0, true)
		draw_circle(Vector2(400.0 + 50.0 * side, 292), 9.0, Color(1.0, 0.55, 0.6, 0.45), true, -1.0, true)
	draw_arc(Vector2(400, 286), 17.0, PI * 0.15, PI * 0.85, 10, EYE, 5.0, true)


func _tooth_mini(centre: Vector2, k: float) -> void:
	var pts := PackedVector2Array()
	for p in CROWN:
		pts.append(centre + (p - Vector2(400, 340)) * k)
	var smooth := Shapes.smooth_closed(pts, 4)
	_poly(smooth, TOOTH)
	draw_polyline(_closed(smooth), TOOTH_EDGE, 3.0, true)
	for side in [-1.0, 1.0]:
		draw_arc(centre + Vector2(30.0 * side * k, -72.0 * k), 9.0 * k, PI * 1.05, PI * 1.95, 8, EYE, 3.0, true)


## Specks that the brush cleans away, a little more on each pass.
func _plaque(kind: String, t: float) -> void:
	var fade := 1.0 - clampf(fposmod(t, 3.0) / 2.6, 0.0, 1.0)
	if fade <= 0.02:
		return
	var spots: Array = []
	match kind:
		"outside":
			spots = [Vector2(322, 230), Vector2(318, 268), Vector2(324, 304), Vector2(330, 205)]
		"inside":
			spots = [Vector2(478, 230), Vector2(482, 268), Vector2(476, 304), Vector2(470, 205)]
		"chewing":
			spots = [Vector2(352, 190), Vector2(400, 214), Vector2(448, 190), Vector2(376, 182), Vector2(426, 182)]
		"gums":
			spots = [Vector2(320, 330), Vector2(350, 334), Vector2(450, 334), Vector2(480, 330)]
	for i in spots.size():
		var p: Vector2 = spots[i]
		draw_circle(p, (9.0 + float(i % 3) * 2.0) * (0.4 + 0.6 * fade), Color(PLAQUE, fade), true, -1.0, true)


## A coloured line along the surface being brushed, so the picture says where.
func _surface_glow(kind: String) -> void:
	var glow := Color(TEAL, 0.6)
	match kind:
		"outside":
			draw_polyline(PackedVector2Array([Vector2(318, 330), Vector2(308, 250), Vector2(326, 198)]), glow, 12.0, true)
		"inside":
			draw_polyline(PackedVector2Array([Vector2(482, 330), Vector2(492, 250), Vector2(474, 198)]), glow, 12.0, true)
		"chewing":
			draw_polyline(PackedVector2Array([Vector2(330, 194), Vector2(372, 176), Vector2(400, 206), Vector2(428, 176), Vector2(470, 194)]), glow, 12.0, true)
		"gums":
			draw_line(Vector2(300, 340), Vector2(500, 340), Color(GUM_DARK, 0.9), 14.0, true)


## Brush with its head at `pos`. Bristles point along -y, the handle along -x
## (rot = 0); `rot` turns it, `flip` mirrors the handle to the other side.
func _brush(pos: Vector2, rot: float, flip: bool, k: float) -> void:
	var xf := _base * Transform2D(rot, pos) * Transform2D(Vector2(-k if flip else k, 0.0), Vector2(0.0, k), Vector2.ZERO)
	draw_set_transform_matrix(xf)
	_cap(Vector2(-60, 0), Vector2(-330, 0), 26.0, TEAL)
	draw_line(Vector2(-110, 0), Vector2(-280, 0), Color.WHITE, 7.0, true)
	_box(Rect2(-62, -14, 112, 28), TEAL.darkened(0.12), 12.0)
	for i in 9:
		var x := -52.0 + float(i) * 12.0
		draw_line(Vector2(x, -12), Vector2(x, -36), BRISTLE, 7.0, true)
		draw_circle(Vector2(x, -36), 3.5, Color.WHITE, true, -1.0, true)
	draw_set_transform_matrix(_base)


## A toothpaste tube, nozzle pointing along +y (rot = 0).
func _tube(pos: Vector2, rot: float, k: float) -> void:
	var xf := _base * Transform2D(rot, pos) * Transform2D(Vector2(k, 0.0), Vector2(0.0, k), Vector2.ZERO)
	draw_set_transform_matrix(xf)
	_box(Rect2(-32, -130, 64, 180), TUBE, 14.0)
	_box(Rect2(-36, -138, 72, 22), TUBE.darkened(0.15), 6.0)
	_box(Rect2(-14, 48, 28, 30), Color("#FFFFFF"), 8.0)
	_poly(Shapes.star(Vector2(0, -42), 20.0, 8.0), Color.WHITE)
	draw_set_transform_matrix(_base)


## A big smiling mouth with teeth (front view) for the finish and the spit scene.
func _smile(c: Vector2, k: float) -> void:
	_box(Rect2(c.x - 230.0 * k, c.y - 120.0 * k, 460.0 * k, 240.0 * k), LIPS, 110.0 * k)
	_box(Rect2(c.x - 196.0 * k, c.y - 92.0 * k, 392.0 * k, 184.0 * k), MOUTH, 88.0 * k)
	_poly(Shapes.ellipse(Vector2(c.x, c.y + 62.0 * k), 90.0 * k, 26.0 * k), TONGUE)
	for i in 6:
		var x := c.x - 180.0 * k + float(i) * 60.0 * k
		_box(Rect2(x, c.y - 88.0 * k, 56.0 * k, 66.0 * k), TOOTH, 16.0 * k)
	for i in 5:
		var x := c.x - 150.0 * k + float(i) * 60.0 * k
		_box(Rect2(x, c.y + 28.0 * k, 56.0 * k, 62.0 * k), TOOTH, 16.0 * k)
