class_name HandsAnimation
extends Control
## Looping, hand-drawn (vector) animations for the handwashing steps.
## Pictures carry the meaning for children who cannot read yet, so every
## step has its own clear animation. With `animated = false` (reduced motion)
## or `preview = true` (small thumbnails) a single still frame is drawn.
##
## show_step(id) takes one of STEP_IDS. The ids are the "anim" values in
## data/content/activities.json.

const STEP_IDS := ["ready", "wet", "soap", "palms", "backs", "fingers", "hook", "thumbs", "tips", "rinse", "dry", "clean"]

const STAGE := Vector2(800, 480)  # drawing space; scaled to fit the control
const STILL_TIME := 1.1           # the frame shown when nothing moves

## How much each picture is enlarged (about its bottom-centre).
const ZOOM := {
	"ready": 1.4, "wet": 1.2, "rinse": 1.2, "soap": 1.25, "palms": 1.5, "backs": 1.35, "fingers": 1.4,
	"hook": 1.2, "thumbs": 1.2, "tips": 1.3, "dry": 1.3, "clean": 1.35,
}

const SKIN := Color("#F7A26B")
const SHADE := Color("#E58A52")
const NAIL := Color("#FBCDB0")
const WATER := Color("#5AB6F0")
const FOAM_EDGE := Color("#BFE3F7")
const TAP := Color("#9AA9B6")
const SOAP := Color("#F9527F")
const TEAL := Color("#14B8B0")
const STAR := Color("#FDC90A")

var animated: bool = true
var preview: bool = false
var step: String = "ready"

var _t: float = 0.0
var _base: Transform2D = Transform2D.IDENTITY


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_step(anim_id: String) -> void:
	if not STEP_IDS.has(anim_id):
		push_warning("HandsAnimation: unknown animation '%s'" % anim_id)
		anim_id = "ready"
	step = anim_id
	_t = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if animated and not preview:
		_t += delta
		queue_redraw()


func _time() -> float:
	return _t if (animated and not preview) else STILL_TIME


# -------------------------------------------------------------------- drawing

func _draw() -> void:
	var s := minf(size.x / STAGE.x, size.y / STAGE.y)
	if s <= 0.0:
		return
	# Frame the lower part of the picture, where the hands are, and fill the width.
	s = minf(size.x / (STAGE.x * 0.9), size.y / (STAGE.y * 0.78))
	var origin := Vector2(size.x / 2.0 - 400.0 * s, size.y - 480.0 * s)
	if preview:
		# Thumbnails: crop to the lower part of the picture where the hands are.
		s = minf(size.x / (STAGE.x * 0.8), size.y / (STAGE.y * 0.62))
		origin = Vector2(size.x / 2.0 - 400.0 * s, size.y - 480.0 * s)
	# Zoom about the bottom-centre so the hands fill the picture.
	var zoom: float = ZOOM.get(step, 1.0)
	var pivot := Vector2(400, 480)
	_base = Transform2D(Vector2(s, 0), Vector2(0, s), origin) \
			* Transform2D(Vector2(zoom, 0), Vector2(0, zoom), pivot * (1.0 - zoom))
	draw_set_transform_matrix(_base)
	match step:
		"wet":
			_anim_water(false)
		"rinse":
			_anim_water(true)
		"soap":
			_anim_soap()
		"palms":
			_anim_palms()
		"backs":
			_anim_backs()
		"fingers":
			_anim_fingers()
		"hook":
			_anim_hook()
		"thumbs":
			_anim_thumbs()
		"tips":
			_anim_tips()
		"dry":
			_anim_dry()
		"clean":
			_anim_clean()
		_:
			_anim_ready()
	draw_set_transform(Vector2.ZERO)


func _anim_ready() -> void:
	var bob := sin(_time() * 2.0) * 5.0
	_hand(Vector2(350, 500 + bob), 0.18, false, "palm")
	_hand(Vector2(450, 500 + bob), -0.18, true, "palm")


func _anim_clean() -> void:
	var t := _time()
	_hand(Vector2(350, 500), 0.18, false, "palm")
	_hand(Vector2(450, 500), -0.18, true, "palm")
	for i in 8:
		var a := TAU * float(i) / 8.0 + 0.3
		var radius := 170.0 + 26.0 * float(i % 2)
		var c := Vector2(400, 330) + Vector2(cos(a) * radius, sin(a) * radius * 0.5)
		var pulse := 0.65 + 0.35 * sin(t * 3.0 + float(i))
		_poly(Shapes.star(c, 20.0 * pulse + 6.0, 8.0 * pulse + 3.0), STAR)


func _anim_water(rinse: bool) -> void:
	var t := _time()
	_tap(400.0)
	var sway := sin(t * 3.0) * 6.0
	_hand(Vector2(338 + sway, 490), 0.3, false, "palm")
	_hand(Vector2(462 - sway, 490), -0.3, true, "palm")
	_water(400.0, 222.0, 336.0, 14.0)
	if rinse:
		# the soap bubbles wash away over each loop
		_bubbles(Vector2(400, 380), 90.0, 12, 1.0 - fposmod(t / 3.0, 1.0))


func _anim_soap() -> void:
	var t := _time()
	var press := maxf(0.0, sin(t * 2.4)) * 14.0
	_box(Rect2(540, 230, 90, 170), SOAP, 22.0)
	_poly(Shapes.star(Vector2(585, 318), 20.0, 8.0), Color("#FFFFFF"))
	_box(Rect2(566, 196 + press, 38, 36), SOAP.darkened(0.15), 8.0)
	draw_line(Vector2(572, 204 + press), Vector2(500, 204 + press), SOAP.darkened(0.15), 12.0, true)
	_hand(Vector2(300, 500), -0.12, false, "palm")
	var grow := clampf(fposmod(t, 2.6) / 2.6 * 1.5, 0.0, 1.0)
	var palm := Vector2(292, 452)
	# a drop of soap falls from the nozzle into the palm, then spreads
	var drop := Vector2(500, 214).lerp(palm, minf(grow * 1.6, 1.0))
	draw_circle(drop, 9.0, Color.WHITE, true, -1.0, true)
	draw_arc(drop, 9.0, 0.0, TAU, 14, FOAM_EDGE, 3.0, true)
	if grow > 0.55:
		var blob_r := 10.0 + 26.0 * (grow - 0.55)
		draw_circle(palm, blob_r, Color.WHITE, true, -1.0, true)
		draw_arc(palm, blob_r, 0.0, TAU, 20, FOAM_EDGE, 3.0, true)


func _anim_palms() -> void:
	var t := _time()
	var rub := sin(t * 3.2) * 24.0
	_hand(Vector2(372, 500 + rub), 0.0, false, "palm")
	_hand(Vector2(428, 500 - rub), 0.0, true, "palm")
	_bubbles(Vector2(400, 360), 70.0, 10, 1.0)


func _anim_backs() -> void:
	var t := _time()
	var swap := int(floor(t / 2.4)) % 2 == 1  # then the other hand
	var slide := sin(t * 3.0) * 26.0
	var dir := -1.0 if swap else 1.0
	_hand(Vector2(400, 510), -0.05 * dir, swap, "back")
	_hand(Vector2(400 + 40.0 * dir + slide * dir, 420), 1.2 * dir, not swap, "palm")
	_bubbles(Vector2(400, 380), 70.0, 8, 1.0)


func _anim_fingers() -> void:
	var t := _time()
	var slide := sin(t * 3.0) * 14.0
	var left_rot := 0.45
	var left_pos := Vector2(320, 510) + Vector2(sin(left_rot), -cos(left_rot)) * slide
	var right_pos := Vector2(480, 510) + Vector2(sin(-left_rot), -cos(-left_rot)) * slide
	_hand(left_pos, left_rot, false, "palm", {"thumb": false})
	_hand(right_pos, -left_rot, true, "palm", {"thumb": false})
	# weave: draw some of the left fingers again on top of the right hand
	_hand(left_pos, left_rot, false, "palm", {"only_fingers": [1, 3]})
	_bubbles(Vector2(400, 340), 60.0, 8, 1.0)


func _anim_hook() -> void:
	var t := _time()
	var slide := sin(t * 3.2) * 16.0
	var rot := 0.75
	var left_pos := Vector2(300, 470) + Vector2(cos(rot), sin(rot)) * slide
	var right_pos := Vector2(500, 470) + Vector2(-cos(rot), sin(rot)) * slide
	_hand(left_pos, rot, false, "palm", {"curl": 0.55, "thumb": false})
	_hand(right_pos, -rot, true, "palm", {"curl": 0.55, "thumb": false})
	_hand(left_pos, rot, false, "palm", {"curl": 0.55, "only_fingers": [0, 2]})
	_bubbles(Vector2(400, 350), 60.0, 8, 1.0)


func _anim_thumbs() -> void:
	var t := _time()
	# one hand with its thumb up, the other hand clasping and twisting it
	_hand(Vector2(380, 520), 0.0, false, "palm", {"curl": 0.9, "thumb": false})
	var thumb_base := Vector2(344, 360)
	_cap(thumb_base, thumb_base + Vector2(0, -92), 28.0, SKIN)
	var twist := sin(t * 4.0) * 0.22
	_hand(Vector2(500, 300), -PI / 2.0 + twist, false, "back", {"curl": 0.95, "thumb": false})
	# a circular arrow around the thumb
	var a0 := t * 3.0
	var centre := Vector2(344, 300)
	draw_arc(centre, 66.0, a0, a0 + 4.2, 24, TEAL, 8.0, true)
	var tip := centre + Vector2(cos(a0 + 4.2), sin(a0 + 4.2)) * 66.0
	var along := Vector2(-sin(a0 + 4.2), cos(a0 + 4.2))
	_poly(PackedVector2Array([tip + along * 22.0, tip - along * 6.0 + along.orthogonal() * 16.0, tip - along * 6.0 - along.orthogonal() * 16.0]), TEAL)
	_bubbles(Vector2(344, 340), 50.0, 6, 1.0)


func _anim_tips() -> void:
	var t := _time()
	# one palm held up flat; the other hand's curled fingertips circle on it
	_hand(Vector2(250, 490), 1.15, false, "palm", {"thumb": false})
	var circle := Vector2(cos(t * 4.0), sin(t * 4.0)) * 14.0
	_hand(Vector2(410, 318) + circle, PI + 0.6, false, "back", {"curl": 0.7, "thumb": false})
	_bubbles(Vector2(318, 440), 45.0, 7, 1.0)


func _anim_dry() -> void:
	var t := _time()
	var rub := sin(t * 3.5) * 16.0
	_hand(Vector2(305, 510 + rub), 0.12, false, "palm")
	_hand(Vector2(495, 510 - rub), -0.12, true, "palm")
	# the towel, held between the hands
	_box(Rect2(335, 290, 130, 200), Color("#D8F3F1"), 14.0)
	_poly(Shapes.rounded_rect(Rect2(335, 290, 130, 200), 14.0), Color("#D8F3F1"))
	draw_polyline(_closed(Shapes.rounded_rect(Rect2(335, 290, 130, 200), 14.0)), TEAL, 5.0, true)
	for i in 4:
		draw_line(Vector2(345, 318 + float(i) * 44.0), Vector2(455, 318 + float(i) * 44.0), TEAL, 8.0, true)
	for i in 3:
		var c := Vector2(260 + float(i) * 140.0, 250 + float(i % 2) * 40.0)
		var pulse := 0.6 + 0.4 * sin(t * 3.0 + float(i))
		_poly(Shapes.star(c, 14.0 * pulse + 4.0, 6.0 * pulse + 2.0), STAR)


# --------------------------------------------------------------- drawing parts

## A hand pointing up, wrist at the origin. view is "palm" or "back".
## opts: curl (0..1 fingers folded), spread, thumb (bool), only_fingers (indices).
func _hand(pos: Vector2, rot: float, flip: bool, view: String, opts: Dictionary = {}) -> void:
	var curl: float = opts.get("curl", 0.0)
	var spread: float = opts.get("spread", 0.12)
	var thumb: bool = opts.get("thumb", true)
	var only: Array = opts.get("only_fingers", [])
	var which: Array = only if not only.is_empty() else [0, 1, 2, 3]
	var xf := _base * Transform2D(rot, pos) * Transform2D(Vector2(-1.0 if flip else 1.0, 0.0), Vector2(0, 1), Vector2.ZERO)
	draw_set_transform_matrix(xf)

	var lengths := [56.0, 68.0, 63.0, 48.0]
	var xs := [-27.0, -9.0, 9.0, 27.0]
	var fan := [-1.2, -0.4, 0.4, 1.2]
	if only.is_empty():
		_poly(Shapes.rounded_rect(Rect2(-24, -2, 48, 140), 12.0), SKIN)  # forearm
		_poly(Shapes.rounded_rect(Rect2(-38, -98, 76, 102), 28.0), SKIN)  # palm
	for i in which:
		var length: float = lengths[i] * (1.0 - 0.62 * curl)
		var dir := Vector2(0, -1).rotated(fan[i] * spread)
		var base := Vector2(xs[i], -82.0)
		_cap(base, base + dir * length, 19.0, SKIN)
		if view == "back":
			_poly(Shapes.ellipse(base + dir * (length - 6.0), 6.0, 8.0, fan[i] * spread), NAIL)
	if only.is_empty():
		if thumb:
			var thumb_base := Vector2(-36, -26)
			_cap(thumb_base, thumb_base + Vector2(-0.8, -1.0).normalized() * 44.0, 22.0, SKIN)
		if view == "palm":
			draw_polyline(PackedVector2Array([Vector2(-22, -44), Vector2(0, -32), Vector2(24, -46)]), SHADE, 3.0, true)
		else:
			for x in xs:
				draw_circle(Vector2(x, -84), 3.0, SHADE, true, -1.0, true)
	draw_set_transform_matrix(_base)


func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var out := points.duplicate()
	out.append(points[0])
	return out


func _cap(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	draw_line(a, b, color, width, true)
	draw_circle(a, width / 2.0, color, true, -1.0, true)
	draw_circle(b, width / 2.0, color, true, -1.0, true)


func _poly(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, color, 1.6, true)


func _box(rect: Rect2, color: Color, radius: float) -> void:
	_poly(Shapes.rounded_rect(rect, radius), color)


func _tap(x: float) -> void:
	_box(Rect2(x - 46, 130, 92, 40), TAP, 10.0)
	_box(Rect2(x - 16, 166, 32, 40), TAP, 8.0)
	_box(Rect2(x - 22, 200, 44, 22), TAP.darkened(0.15), 8.0)


func _water(x: float, y_from: float, y_to: float, width: float) -> void:
	var t := _time()
	draw_rect(Rect2(x - 9, y_from - 6, 18, y_to - y_from + 6), Color(WATER, 0.28))
	for i in 10:
		var phase := fposmod(t * 1.6 + float(i) * 0.1, 1.0)
		var p := Vector2(x + sin(float(i) * 2.1) * width, lerpf(y_from, y_to, phase))
		_poly(Shapes.ellipse(p, 5.0, 9.0), WATER)


func _bubbles(centre: Vector2, spread_radius: float, count: int, alpha: float) -> void:
	if alpha <= 0.02:
		return
	var t := _time()
	for i in count:
		var a := float(i) * 2.399
		var r := spread_radius * (0.35 + 0.65 * fposmod(float(i) * 0.37, 1.0))
		var p := centre + Vector2(cos(a) * r, sin(a) * r * 0.7)
		p.y -= fposmod(t * 18.0 + float(i) * 11.0, 26.0)
		var radius := 7.0 + fposmod(float(i) * 5.3, 9.0)
		draw_circle(p, radius, Color(1, 1, 1, 0.88 * alpha), true, -1.0, true)
		draw_arc(p, radius, 0.0, TAU, 14, Color(FOAM_EDGE, alpha), 2.0, true)
