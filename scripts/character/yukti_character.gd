class_name YuktiCharacter
extends Node2D
## Yukti, drawn procedurally as flat vectors (no image files).
##
## Public API (keep stable: real illustrated art can replace the drawing later):
##   show_mood(name)                      pose + expression pairings; use these in game code
##   set_expression(name), set_pose(name), show_state(pose, expression)
##   hop(), play_idle(kind), gaze_target  (gaze_target: global Vector2 to look at, or null)
## Names come from EXPRESSIONS, POSES and MOODS below. She also follows the
## pointer with her eyes and fidgets when idle; both stop in reduced-motion mode.
##
## Coordinates: origin = centre of the feet on the ground, y grows downward,
## so the head is around y = -340. Total size is roughly 300 x 445 units.
## Wrap in a CharacterSlot to scale her into a layout.

const SKIN := Color("#F7A26B")
const SKIN_SHADE := Color("#E58A52")
const HAIR := Color("#3A1A12")
const HAIR_LIGHT := Color("#4A2318")
const SHIRT_DARK := Color("#0C9690")
const HAIR_TIE := Color("#F9527F")
const SHIRT := Color("#14B8B0")
const STAR := Color("#FDC90A")
const JEANS := Color("#2F5BA6")
const CUFF := Color("#5A91C5")
const SHOE := Color("#F9527F")
const WHITE := Color("#FFFFFF")
const EYE := Color("#2B100C")
const MOUTH_IN := Color("#8E2B3A")
const TONGUE := Color("#F27A8C")
const BLUSH := Color(1.0, 0.4, 0.5, 0.32)
const SHADOW := Color(0, 0, 0, 0.14)

const HEAD_C := Vector2(0, -338)
const NECK := Vector2(0, -268)
const SHOULDER := Vector2(54, -246)  # right shoulder (screen right); left is mirrored
const UPPER := 54.0
const FORE := 50.0
const BROW_Y := -372.0
const EYE_X := 30.0
const EYE_Y := -336.0
const MOUTH_Y := -298.0

## brow_l / brow_r = [inner, outer] vertical offsets in units (negative = raised).
## "l" is the screen-left brow. Optional keys: eye ("round"|"arc_up"), size, look, tilt, moffset.
const EXPRESSIONS := {
	"happy": {"brow_l": [-2.0, -6.0], "brow_r": [-2.0, -6.0], "mouth": "open", "mw": 40.0, "mh": 22.0},
	"curious": {"look": Vector2(0.6, -0.5), "brow_l": [0.0, -2.0], "brow_r": [-14.0, -20.0], "mouth": "smile", "mw": 30.0, "mh": 9.0, "moffset": Vector2(6, 0), "tilt": -0.08},
	"surprised": {"size": 1.15, "brow_l": [-14.0, -18.0], "brow_r": [-14.0, -18.0], "mouth": "o", "mw": 11.0, "mh": 15.0},
	"thinking": {"look": Vector2(0.8, -0.8), "brow_l": [2.0, 4.0], "brow_r": [-12.0, -8.0], "mouth": "flat", "mw": 22.0, "mh": 3.0, "moffset": Vector2(8, 0), "tilt": 0.1},
	"oops": {"look": Vector2(0, 0.3), "brow_l": [-9.0, 4.0], "brow_r": [-9.0, 4.0], "mouth": "wavy", "mw": 32.0, "mh": 4.0, "tilt": 0.06},
	"excited": {"eye": "arc_up", "brow_l": [-10.0, -12.0], "brow_r": [-10.0, -12.0], "mouth": "open", "mw": 48.0, "mh": 32.0},
	"concerned": {"look": Vector2(0, 0.5), "brow_l": [-10.0, 5.0], "brow_r": [-10.0, 5.0], "mouth": "frown", "mw": 26.0, "mh": 9.0, "tilt": 0.05},
	"proud": {"brow_l": [-8.0, -10.0], "brow_r": [-8.0, -10.0], "mouth": "smile", "mw": 38.0, "mh": 13.0},
	"giggle": {"eye": "arc_up", "brow_l": [-6.0, -10.0], "brow_r": [-6.0, -10.0], "mouth": "open", "mw": 46.0, "mh": 28.0, "tilt": 0.08},
	"determined": {"brow_l": [6.0, -3.0], "brow_r": [6.0, -3.0], "mouth": "smile", "mw": 26.0, "mh": 6.0},
}

## Hand targets (r = screen right, l = screen left) in character coordinates.
## rb / lb choose which way the elbow bends (+1 or -1). re / le force an elbow position.
## rhand / lhand: "relaxed" (default), "open", "point" or "fist".
const POSES := {
	"idle": {"r": Vector2(78, -142), "l": Vector2(-78, -142), "rb": -1, "lb": 1},
	"hips": {"r": Vector2(52, -168), "l": Vector2(-52, -168), "rb": -1, "lb": 1},
	# Yukti is right-handed. She faces us, so her right hand is the one on the
	# screen's LEFT ("l"): every one-handed action (point, wave, think) uses it.
	"point": {"r": Vector2(52, -168), "l": Vector2(-104, -344), "rb": -1, "lb": -1, "lhand": "point"},
	"wave": {"r": Vector2(78, -142), "l": Vector2(-116, -340), "rb": -1, "lb": -1, "wave": "l", "lhand": "open"},
	"celebrate": {"r": Vector2(112, -410), "l": Vector2(-112, -410), "rb": 1, "lb": -1, "rhand": "open", "lhand": "open"},
	"think": {"r": Vector2(78, -142), "l": Vector2(-32, -268), "le": Vector2(-80, -202), "rb": -1, "lb": -1, "lhand": "fist"},
	"namaste": {"r": Vector2(9, -214), "l": Vector2(-9, -214), "rb": -1, "lb": 1, "rhand": "namaste", "lhand": "namaste"},
	"shrug": {"r": Vector2(104, -204), "l": Vector2(-104, -204), "rb": -1, "lb": 1, "rhand": "open", "lhand": "open"},
}

## Named pairings of pose + expression. Game code should use these (show_mood)
## so Yukti always looks consistent: e.g. thinking is the Think pose AND the
## Thinking face; finishing an activity is Celebrate + Proud.
const MOODS := {
	"resting": ["idle", "happy"],
	"greeting": ["wave", "happy"],
	"namaste": ["namaste", "proud"],
	"explaining": ["point", "happy"],
	"thinking": ["think", "thinking"],
	"done": ["celebrate", "proud"],
	"cheering": ["celebrate", "excited"],
	"oops": ["shrug", "oops"],
	"curious": ["hips", "curious"],
	"determined": ["hips", "determined"],
}

const IDLE_KINDS := ["look", "tilt", "tap"]
const IDLE_LENGTH := {"look": 2.4, "tilt": 1.8, "tap": 1.4}

## Turn off for reduced-motion: no blinking, bobbing, waving, hopping, eye
## tracking or fidgeting; poses and expressions snap. Switched off
## automatically when the grown-ups "Reduce motion" setting is on.
var animated: bool = true:
	set(value):
		animated = value
		if not value:
			_cancel_idle()
			_cur = _goal.duplicate()
			_tilt = _goal_tilt
			_look = Vector2.ZERO
			queue_redraw()

## Global position she looks at. null = follow the pointer once it has been used.
var gaze_target: Variant = null

var _expression: String = "happy"
var _pose: String = "idle"
var _time: float = 0.0
var _blink_in: float = 2.5
var _blink_left: float = 0.0
var _jump: float = 0.0
var _tilt: float = 0.0
var _goal_tilt: float = 0.0
var _rhand: String = "relaxed"
var _lhand: String = "relaxed"
## How quickly her arms move into a new pose. Higher = snappier. Calm screens
## (the Title greeting) lower it so changes between poses feel gentle.
var pose_speed: float = 14.0

var _wave_arm: String = ""  # "l" / "r" = which arm waves, "" = none
var _wave_side: String = ""  # the arm that last waved, while the wave eases out
var _wave_amp: float = 0.0
var _joined: bool = false  # are the folded hands drawn as one shape right now
var _nod: float = 0.0
var _cur: Dictionary = {}
var _goal: Dictionary = {}
var _look: Vector2 = Vector2.ZERO  # smoothed gaze, -1..1 on each axis
var _pointer_seen: bool = false
var _idle_in: float = 5.0
var _idle_kind: String = ""
var _idle_t: float = 0.0
var _idle_tilt: float = 0.0
var _idle_look: Vector2 = Vector2.ZERO
var _foot_lift: float = 0.0


func _init() -> void:
	_resolve_pose("idle")
	_cur = _goal.duplicate()


func _ready() -> void:
	# The grown-ups setting can only switch motion off, never force it on.
	# Looked up by path (not by name) so tool scripts without autoloads still compile.
	var store := get_node_or_null("/root/SaveStore")
	if store != null and store.get("reduced_motion") == true:
		animated = false


## Touch/mouse activity switches on pointer-following (not before, so a
## touch-only device does not stare at the top-left corner on start-up).
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton \
			or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_pointer_seen = true


func set_expression(expression_name: String) -> void:
	if not EXPRESSIONS.has(expression_name):
		push_warning("YuktiCharacter: unknown expression '%s'" % expression_name)
		expression_name = "happy"
	_expression = expression_name
	_goal_tilt = float((EXPRESSIONS[_expression] as Dictionary).get("tilt", 0.0))
	if not animated:
		_tilt = _goal_tilt
	queue_redraw()


func set_pose(pose_name: String) -> void:
	if not POSES.has(pose_name):
		push_warning("YuktiCharacter: unknown pose '%s'" % pose_name)
		pose_name = "idle"
	_pose = pose_name
	_resolve_pose(pose_name)
	_cancel_idle()
	if not animated:
		_cur = _goal.duplicate()
	queue_redraw()


func show_state(pose_name: String, expression_name: String) -> void:
	set_pose(pose_name)
	set_expression(expression_name)


func show_mood(mood_name: String) -> void:
	if not MOODS.has(mood_name):
		push_warning("YuktiCharacter: unknown mood '%s'" % mood_name)
		mood_name = "resting"
	var pair: Array = MOODS[mood_name]
	show_state(pair[0], pair[1])


## Where her eyes are pointing right now (-1..1 per axis).
func get_gaze() -> Vector2:
	return _gaze()


func is_idle_playing() -> bool:
	return _idle_kind != ""


## A small fidget ("look" around, "tilt" the head, "tap" a foot). Only while
## standing in the idle or hips pose, and never in reduced-motion mode.
func play_idle(kind: String) -> void:
	if not animated or not IDLE_KINDS.has(kind) or not (_pose == "idle" or _pose == "hips"):
		return
	_idle_kind = kind
	_idle_t = float(IDLE_LENGTH[kind])
	_idle_in = randf_range(6.0, 10.0)


func _cancel_idle() -> void:
	_idle_kind = ""
	_idle_tilt = 0.0
	_idle_look = Vector2.ZERO
	_foot_lift = 0.0


func get_expression() -> String:
	return _expression


func get_pose() -> String:
	return _pose


## A small happy bounce.
func hop() -> void:
	if not animated:
		return
	var tween := create_tween()
	tween.tween_property(self, "_jump", -34.0, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "_jump", 0.0, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _process(delta: float) -> void:
	if not animated:
		return
	_time += delta
	if _blink_left > 0.0:
		_blink_left -= delta
	else:
		_blink_in -= delta
		if _blink_in <= 0.0:
			_blink_left = 0.14
			_blink_in = randf_range(2.2, 4.8)
	var k := 1.0 - exp(-delta * pose_speed)
	for key in _goal:
		_cur[key] = (_cur[key] as Vector2).lerp(_goal[key], k)
	_tilt = lerpf(_tilt, _goal_tilt, k)
	# Ease the wave in and out; remember which arm was waving while it winds down.
	if _wave_arm != "":
		_wave_side = _wave_arm
	_wave_amp = move_toward(_wave_amp, 1.0 if _wave_arm != "" else 0.0, delta * 1.6)
	_update_gaze(delta)
	_update_idle(delta)
	queue_redraw()


func _update_gaze(delta: float) -> void:
	var goal := Vector2.ZERO
	var point: Variant = gaze_target
	if point == null and _pointer_seen:
		point = get_global_mouse_position()
	if point != null:
		var offset: Vector2 = (point as Vector2) - to_global(Vector2(0, EYE_Y))
		var reach := 240.0 * absf(global_scale.x)
		if offset.length() > 1.0 and reach > 0.0:
			goal = offset.normalized() * clampf(offset.length() / reach, 0.0, 1.0)
	_look = _look.lerp(goal, 1.0 - exp(-delta * 9.0))


func _update_idle(delta: float) -> void:
	if _idle_kind == "":
		if _pose == "idle" or _pose == "hips":
			_idle_in -= delta
			if _idle_in <= 0.0:
				play_idle(IDLE_KINDS.pick_random())
		return
	_idle_t -= delta
	var length: float = IDLE_LENGTH[_idle_kind]
	var progress := clampf(1.0 - _idle_t / length, 0.0, 1.0)
	var envelope := sin(progress * PI)
	match _idle_kind:
		"look":
			_idle_look = Vector2(sin(progress * TAU * 1.25) * 0.95 * envelope, -0.1 * envelope)
		"tilt":
			_idle_tilt = 0.08 * envelope
		"tap":
			_foot_lift = maxf(0.0, sin(progress * TAU * 3.0)) * 7.0 * envelope
	if _idle_t <= 0.0:
		_cancel_idle()


## Pointer-following, unless a fidget is looking around.
func _gaze() -> Vector2:
	return _idle_look if _idle_kind == "look" else _look


# ---------------------------------------------------------------- pose maths

func _resolve_pose(pose_name: String) -> void:
	var p: Dictionary = POSES[pose_name]
	var left_shoulder := Vector2(-SHOULDER.x, SHOULDER.y)
	var right := _solve_arm(SHOULDER, p["r"], int(p.get("rb", -1)))
	var left := _solve_arm(left_shoulder, p["l"], int(p.get("lb", 1)))
	_goal = {
		"rh": p["r"] if p.has("re") else right[1],
		"re": p["re"] if p.has("re") else right[0],
		"lh": p["l"] if p.has("le") else left[1],
		"le": p["le"] if p.has("le") else left[0],
	}
	_rhand = str(p.get("rhand", "relaxed"))
	_lhand = str(p.get("lhand", "relaxed"))
	_wave_arm = str(p.get("wave", ""))


## Two-bone solve. Returns [elbow, hand]; the hand is pulled in if out of reach.
func _solve_arm(shoulder: Vector2, target: Vector2, bend: int) -> PackedVector2Array:
	var to_target := target - shoulder
	var dist := clampf(to_target.length(), 20.0, UPPER + FORE - 2.0)
	var theta := to_target.angle()
	var cos_a := clampf((UPPER * UPPER + dist * dist - FORE * FORE) / (2.0 * UPPER * dist), -1.0, 1.0)
	var elbow := shoulder + Vector2.from_angle(theta + float(bend) * acos(cos_a)) * UPPER
	var hand := shoulder + Vector2.from_angle(theta) * dist
	return PackedVector2Array([elbow, hand])


# -------------------------------------------------------------------- drawing

func _draw() -> void:
	var bob := Vector2(0, _jump)
	if animated:
		bob.y += sin(_time * 2.2) * 2.0
	# The head turns about the neck, so build a matrix around that pivot.
	var head := Transform2D(0.0, bob + Vector2(0, _nod)) *Transform2D(0.0, NECK) * Transform2D(_tilt + _idle_tilt, Vector2.ZERO) * Transform2D(0.0, -NECK)
	draw_set_transform(Vector2.ZERO)
	_draw_shadow()
	_draw_legs(Vector2(0, _jump))
	# Back to front: hair behind the body, body, then the face, then the arms.
	draw_set_transform_matrix(head)
	_draw_hair_back()
	draw_set_transform(bob)
	_draw_torso()
	draw_set_transform_matrix(head)
	_draw_head()
	draw_set_transform(bob)
	_draw_arms()
	draw_set_transform(Vector2.ZERO)


func _draw_shadow() -> void:
	_poly(Shapes.ellipse(Vector2(0, 2), 92.0, 12.0), SHADOW)


func _draw_legs(offset: Vector2) -> void:
	draw_set_transform(offset)
	draw_rect(Rect2(-48, -162, 96, 44), JEANS)
	for side in [-1, 1]:
		var x: float = 31.0 * side
		_poly(Shapes.rounded_rect(Rect2(x - 22, -150, 44, 98), 10.0), JEANS)
		draw_rect(Rect2(x - 13, -52, 26, 30), SKIN)  # calf below the rolled cuff
		_poly(Shapes.rounded_rect(Rect2(x - 25, -72, 50, 22), 9.0), CUFF)
		# sneaker: body, white sole, white toe cap
		var lift := _foot_lift if side == 1 else 0.0  # the foot tap lifts the right shoe
		var shoe_c := Vector2(x + 3.0 * side, -15 - lift)
		_poly(Shapes.ellipse(shoe_c, 27.0, 16.0), SHOE)
		_poly(Shapes.ellipse(shoe_c + Vector2(0, 9), 28.0, 7.0), WHITE)
		_poly(Shapes.ellipse(shoe_c + Vector2(13.0 * side, -1), 10.0, 10.0), WHITE)
		draw_line(shoe_c + Vector2(-8, -10), shoe_c + Vector2(4, -12), WHITE, 3.0, true)


## Hair that sits behind the head and body. Only the top of the head gets a
## hair cap (cut off above the cheeks), so no hair shows below the face.
func _draw_hair_back() -> void:
	var cap := PackedVector2Array()
	for i in 25:
		var a := PI + PI * float(i) / 24.0
		cap.append(Vector2(cos(a) * 85.0, -346.0 + sin(a) * 80.0))
	cap.append(Vector2(80, -334))
	cap.append(Vector2(-80, -334))
	_poly(cap, HAIR)
	var sway := (sin(_time * 1.7) * 0.05 if animated else 0.0) - _tilt * 0.6
	for side in [-1, 1]:
		var tie := Vector2(88.0 * side, -364)
		# Ponytail: a teardrop that flicks outward at the tip, hinged at the tie.
		var shape := PackedVector2Array([
			Vector2(0, -12), Vector2(20, -8), Vector2(38, 10), Vector2(48, 40), Vector2(50, 76),
			Vector2(42, 106), Vector2(26, 124), Vector2(10, 118), Vector2(2, 98),
			Vector2(-6, 68), Vector2(-14, 36), Vector2(-12, 6),
		])
		var pts := PackedVector2Array()
		for p in Shapes.smooth_closed(shape, 5):
			pts.append(tie + Vector2(p.x * side, p.y).rotated(sway * side))
		_poly(pts, HAIR)
		draw_polyline(PackedVector2Array([
			tie + Vector2(22.0 * side, 16).rotated(sway * side),
			tie + Vector2(33.0 * side, 44).rotated(sway * side),
			tie + Vector2(36.0 * side, 66).rotated(sway * side),
			tie + Vector2(31.0 * side, 90).rotated(sway * side),
		]), HAIR_LIGHT, 6.0, true)
		_poly(Shapes.ellipse(tie, 13.0, 16.0), HAIR_TIE)


func _draw_torso() -> void:
	var torso := PackedVector2Array([
		Vector2(-62, -250), Vector2(-50, -262), Vector2(50, -262), Vector2(62, -250),
		Vector2(58, -205), Vector2(54, -150), Vector2(-54, -150), Vector2(-58, -205),
	])
	_poly(Shapes.smooth_closed(torso, 5), SHIRT)
	_poly(Shapes.rounded_rect(Rect2(-13, -280, 26, 28), 9.0), SKIN)  # neck
	# round neckline, with a soft shadow where the chin falls on the neck
	_poly(Shapes.ellipse(Vector2(0, -262), 21.0, 12.0), SKIN)
	var rim := PackedVector2Array()
	for i in 17:
		var a := PI * float(i) / 16.0
		rim.append(Vector2(0, -262) + Vector2(cos(a) * 21.0, sin(a) * 12.0))
	draw_polyline(rim, SHIRT_DARK, 4.0, true)
	_poly(Shapes.ellipse(Vector2(0, -270), 16.0, 7.0), SKIN_SHADE)
	_poly(Shapes.star(Vector2(0, -204), 27.0, 11.5), STAR)


func _draw_arms() -> void:
	# The wave eases in and out (amplitude) instead of switching on and off.
	var wob := sin(_time * 8.0) * 16.0 * _wave_amp if animated else 0.0
	var rh: Vector2 = _cur["rh"]
	var lh: Vector2 = _cur["lh"]
	if _wave_side == "r":
		rh.x += wob
	elif _wave_side == "l":
		lh.x += wob

	# The folded-hands shape is drawn only while the hands are actually
	# together, so it neither pops in early nor vanishes while they part.
	var near := ((_cur["rh"] as Vector2) - (_cur["lh"] as Vector2)).length() < 34.0
	if _pose == "namaste" and near:
		_joined = true
	elif not near:
		_joined = false
	var right_kind := "namaste" if _joined else ("open" if _rhand == "namaste" else _rhand)
	var left_kind := "namaste" if _joined else ("open" if _lhand == "namaste" else _lhand)
	_draw_arm(SHOULDER, _cur["re"], rh, true, right_kind)
	_draw_arm(Vector2(-SHOULDER.x, SHOULDER.y), _cur["le"], lh, false, left_kind)
	if _joined:
		_draw_namaste(((_cur["rh"] as Vector2) + (_cur["lh"] as Vector2)) / 2.0)


## Both palms pressed together, fingers up.
func _draw_namaste(centre: Vector2) -> void:
	_limb(centre + Vector2(0, 2), centre + Vector2(0, -32), 27.0, SKIN)
	draw_line(centre + Vector2(0, -8), centre + Vector2(0, -34), SKIN_SHADE, 2.5, true)  # where the palms meet
	_limb(centre + Vector2(-6, 4), centre + Vector2(-5, -6), 7.0, SKIN)  # thumbs
	_limb(centre + Vector2(6, 4), centre + Vector2(5, -6), 7.0, SKIN)


## A small bow of the head, as when greeting. `slowness` 1 = quick, 2+ = calm.
func nod(slowness: float = 1.0) -> void:
	if not animated or not is_inside_tree():
		return
	var tween := create_tween()
	tween.tween_property(self, "_nod", 9.0, 0.2 * slowness).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "_nod", 0.0, 0.35 * slowness).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


## Order matters: upper arm, then the sleeve over it, then the forearm and
## hand in front (so a bent arm, as in the Think pose, shows its forearm).
func _draw_arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, wristband: bool, hand_kind: String) -> void:
	_limb(shoulder, elbow, 22.0, SKIN)
	_limb(shoulder, shoulder.lerp(elbow, 0.55), 30.0, SHIRT)  # short sleeve
	_limb(elbow, hand, 20.0, SKIN)
	var along := (hand - elbow).normalized()
	if wristband:
		var c := hand - along * 17.0
		var perp := along.orthogonal()
		draw_line(c - perp * 11.0, c + perp * 11.0, HAIR_TIE, 8.0, true)
	_draw_hand(hand, along, hand_kind)


## `forward` points along the forearm, from wrist toward fingertips.
func _draw_hand(hand: Vector2, forward: Vector2, kind: String) -> void:
	var f := forward if forward != Vector2.ZERO else Vector2.DOWN
	var side := f.orthogonal()
	if side.x * hand.x > 0.0:
		side = -side  # the thumb faces the middle of the body
	match kind:
		"open":
			draw_circle(hand, 13.0, SKIN, true, -1.0, true)
			for i in 4:
				var t := (float(i) - 1.5) / 1.5  # -1 .. 1 across the hand
				var base := hand + f * 7.0 + side * (-t * 7.0)
				var length := 14.0 + (4.0 if (i == 1 or i == 2) else 0.0)
				# Splay each finger away from the middle, on whichever side the thumb is.
				var direction := (f - side * t * 0.4).normalized()
				_limb(base, base + direction * length, 6.5, SKIN)
			_limb(hand + side * 8.0, hand + side * 20.0 + f * 7.0, 8.5, SKIN)
		"point":
			draw_circle(hand, 13.5, SKIN, true, -1.0, true)
			_limb(hand + f * 6.0, hand + f * 34.0, 9.0, SKIN)  # index finger
			_limb(hand + side * 8.0, hand + side * 11.0 + f * 1.0, 8.0, SKIN)  # thumb tucked in
		"namaste":
			pass  # drawn as one joined shape by _draw_namaste
		"fist":
			draw_circle(hand, 13.5, SKIN, true, -1.0, true)
			_limb(hand + side * 7.0 + f * 4.0, hand + side * 11.0 + f * 12.0, 8.0, SKIN)
			draw_arc(hand + f * 7.0, 8.0, f.angle() - 0.9, f.angle() + 0.9, 8, SKIN_SHADE, 2.0, true)  # finger line
		_:
			draw_circle(hand, 12.5, SKIN, true, -1.0, true)
			_limb(hand + side * 8.0, hand + side * 14.0 + f * 9.0, 8.0, SKIN)


## Filled polygon plus an antialiased outline in the same colour. The
## Compatibility renderer has no 2D MSAA, so this softens the jagged edges.
func _poly(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, color, 1.6, true)


func _limb(from: Vector2, to: Vector2, width: float, color: Color) -> void:
	draw_line(from, to, color, width, true)
	draw_circle(from, width / 2.0, color, true, -1.0, true)
	draw_circle(to, width / 2.0, color, true, -1.0, true)


func _draw_head() -> void:
	var ex: Dictionary = EXPRESSIONS[_expression]
	for side in [-1, 1]:
		_poly(Shapes.ellipse(Vector2(75.0 * side, -332), 12.0, 14.0), SKIN)
		draw_circle(Vector2(76.0 * side, -316), 4.5, STAR, true, -1.0, true)  # earring
	_poly(Shapes.ellipse(HEAD_C, 75.0, 70.0), SKIN)
	for side in [-1, 1]:
		draw_circle(Vector2(46.0 * side, -312), 13.0, BLUSH, true, -1.0, true)
	draw_arc(Vector2(0, -320), 6.0, 0.25 * PI, 0.75 * PI, 8, SKIN_SHADE, 3.0, true)  # nose
	_draw_eyes(ex)
	_draw_brows(ex)
	_draw_mouth(ex)
	_draw_front_hair()


func _draw_eyes(ex: Dictionary) -> void:
	# An emotion that has its own gaze (thinking looks up, oops looks down)
	# wins; otherwise the eyes follow the pointer or a fidget.
	var look: Vector2 = ex["look"] if ex.has("look") else _gaze()
	var size_scale: float = ex.get("size", 1.0)
	var closed := _blink_left > 0.0 and animated
	var kind: String = ex.get("eye", "round")
	for side in [-1, 1]:
		var c := Vector2(EYE_X * side, EYE_Y)
		if kind == "arc_up":
			draw_arc(c + Vector2(0, 6), 14.0, PI * 1.08, PI * 1.92, 14, EYE, 5.5, true)
		elif closed:
			draw_arc(c + Vector2(0, -2), 13.0, PI * 0.12, PI * 0.88, 12, EYE, 5.0, true)
		else:
			_poly(Shapes.ellipse(c, 18.5 * size_scale, 22.0 * size_scale), WHITE)
			var iris := c + look * Vector2(4.0, 5.0)
			draw_circle(iris, 14.5 * size_scale, EYE, true, -1.0, true)
			draw_circle(iris + Vector2(-5, -6), 5.0 * size_scale, WHITE, true, -1.0, true)
			# upper lid line with a small lash flick at the outer corner
			var lid_r := 18.5 * size_scale
			draw_arc(c + Vector2(0, 1), lid_r, PI * 1.02, PI * 1.98, 16, EYE, 4.5, true)
			draw_line(c + Vector2(lid_r * side, 0), c + Vector2((lid_r + 6.0) * side, -6.0), EYE, 3.5, true)


func _draw_brows(ex: Dictionary) -> void:
	var left: Array = ex.get("brow_l", [0.0, 0.0])
	var right: Array = ex.get("brow_r", [0.0, 0.0])
	_brow(-1.0, float(left[0]), float(left[1]))
	_brow(1.0, float(right[0]), float(right[1]))


func _brow(side: float, inner_off: float, outer_off: float) -> void:
	var inner := Vector2(14.0 * side, BROW_Y + inner_off)
	var outer := Vector2(46.0 * side, BROW_Y + outer_off + 4.0)
	var mid := inner.lerp(outer, 0.5) + Vector2(0, -4)
	draw_polyline(PackedVector2Array([inner, mid, outer]), HAIR, 6.5, true)
	draw_circle(inner, 3.2, HAIR, true, -1.0, true)
	draw_circle(outer, 3.2, HAIR, true, -1.0, true)


func _draw_mouth(ex: Dictionary) -> void:
	var c := Vector2(0, MOUTH_Y) + Vector2(ex.get("moffset", Vector2.ZERO))
	var w: float = ex.get("mw", 30.0)
	var h: float = ex.get("mh", 10.0)
	match String(ex.get("mouth", "smile")):
		"open":
			var pts := PackedVector2Array()
			for i in 17:
				var a := PI * float(i) / 16.0
				pts.append(c + Vector2(cos(a) * w / 2.0, sin(a) * h))
			_poly(pts, MOUTH_IN)
			_poly(Shapes.ellipse(c + Vector2(0, h * 0.72), w * 0.28, h * 0.3), TONGUE)
			draw_rect(Rect2(c.x - w * 0.36, c.y, w * 0.72, h * 0.26), WHITE)
		"smile":
			_curve(c, w, h, 1.0)
		"frown":
			_curve(c, w, h, -1.0)
		"o":
			_poly(Shapes.ellipse(c + Vector2(0, 4), w, h), MOUTH_IN)
		"wavy":
			var pts2 := PackedVector2Array()
			for i in 21:
				var t := float(i) / 20.0
				pts2.append(c + Vector2((t - 0.5) * w, sin(t * TAU * 1.5) * h))
			draw_polyline(pts2, MOUTH_IN, 5.0, true)
		"flat":
			draw_line(c + Vector2(-w / 2.0, -h), c + Vector2(w / 2.0, h), MOUTH_IN, 5.0, true)


func _curve(c: Vector2, w: float, h: float, direction: float) -> void:
	var pts := PackedVector2Array()
	for i in 21:
		var t := float(i) / 20.0 * 2.0 - 1.0
		pts.append(c + Vector2(t * w / 2.0, direction * h * (1.0 - t * t) - (h if direction < 0.0 else 0.0)))
	draw_polyline(pts, MOUTH_IN, 5.0, true)
	draw_circle(pts[0], 2.5, MOUTH_IN, true, -1.0, true)
	draw_circle(pts[20], 2.5, MOUTH_IN, true, -1.0, true)


func _draw_front_hair() -> void:
	var fringe := PackedVector2Array([
		Vector2(-80, -326), Vector2(-82, -366), Vector2(-60, -402), Vector2(-14, -416),
		Vector2(36, -408), Vector2(72, -384), Vector2(82, -340),
		Vector2(70, -352), Vector2(52, -374), Vector2(22, -388), Vector2(-14, -378),
		Vector2(-46, -354), Vector2(-66, -330),
	])
	_poly(Shapes.smooth_closed(fringe, 6), HAIR)
	# a soft shine across the crown
	draw_polyline(PackedVector2Array([Vector2(-52, -394), Vector2(-20, -408), Vector2(20, -406), Vector2(48, -394)]), HAIR_LIGHT, 7.0, true)
