class_name StepAnimation
extends Control
## Base for the looping, hand-drawn (vector) pictures that show each step of a
## routine (HandsAnimation for washing hands, TeethAnimation for brushing).
## Pictures carry the meaning for children who cannot read yet, so every step
## has its own clear animation. With `animated = false` (reduced motion) or
## `preview = true` (small thumbnails) a single still frame is drawn.
##
## A subclass provides: step_ids(), _draw_step(), and optionally _zoom(),
## _main_frame() and _thumb_frame(). The ids are the "anim" values in
## data/content/activities.json.

const STAGE := Vector2(800, 480)  # drawing space; scaled to fit the control
const STILL_TIME := 1.1           # the frame shown when nothing moves

const WATER := Color("#5AB6F0")
const FOAM_EDGE := Color("#BFE3F7")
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


## The animation ids this picture can show.
func step_ids() -> Array:
	return ["ready"]


func show_step(anim_id: String) -> void:
	if not step_ids().has(anim_id):
		push_warning("%s: unknown animation '%s'" % [get_script().get_global_name(), anim_id])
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


# ------------------------------------------------- framing (override as needed)

## Enlarges the picture about its bottom-centre.
func _zoom() -> float:
	return 1.0


## Fraction of the stage [width, height] shown on the big card.
func _main_frame() -> Vector2:
	return Vector2(1.0, 1.0)


## Fraction of the stage [width, height] shown in a small picture card.
func _thumb_frame() -> Vector2:
	return Vector2(1.0, 1.0)


## Draw the current step in stage coordinates (800 x 480).
func _draw_step() -> void:
	pass


func _draw() -> void:
	var frame := _thumb_frame() if preview else _main_frame()
	var s := minf(size.x / (STAGE.x * frame.x), size.y / (STAGE.y * frame.y))
	if s <= 0.0:
		return
	var origin := Vector2(size.x / 2.0 - 400.0 * s, size.y - 480.0 * s)
	# Zoom about the bottom-centre so the subject fills the picture.
	var zoom := _zoom()
	var pivot := Vector2(400, 480)
	_base = Transform2D(Vector2(s, 0), Vector2(0, s), origin) \
			* Transform2D(Vector2(zoom, 0), Vector2(0, zoom), pivot * (1.0 - zoom))
	draw_set_transform_matrix(_base)
	_draw_step()
	draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------- drawing helpers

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
