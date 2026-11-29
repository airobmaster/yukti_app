class_name StageBar
extends Control
## A path with a marker for each stage. It fills as stars are won, so a child
## sees how far it is to the next stage without counting stars. The markers are
## spaced evenly and the stars needed for each are evenly spaced too (0, 5, 10,
## 15 stars for four stages). Names under the markers are for readers and
## grown-ups; the picture alone says "you are this far".

const NAMES := ["Starter", "Explorer", "Helper", "Superstar"]
const GOLD := Color("#FDC90A")
const GREY := Color("#E6DFD0")

var total: int = 0
var maximum: int = 15


func _init() -> void:
	custom_minimum_size = Vector2(0, 92)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_progress(stars_won: int, stars_possible: int) -> void:
	total = maxi(stars_won, 0)
	maximum = maxi(stars_possible, 1)
	queue_redraw()


## Stars needed for stage `index` (0 for the first).
func threshold(index: int) -> int:
	return int(round(float(maximum) * float(index) / float(NAMES.size() - 1)))


## Index of the stage the child has reached (the last one whose stars are won).
func current_stage() -> int:
	var reached := 0
	for i in NAMES.size():
		if total >= threshold(i):
			reached = i
	return reached


func is_complete() -> bool:
	return total >= maximum


## Fraction (0 to 1) along the whole path.
func fraction() -> float:
	return clampf(float(total) / float(maximum), 0.0, 1.0)


func _draw() -> void:
	var margin := 70.0
	var y := 30.0
	var left := margin
	var right := size.x - margin
	if right <= left:
		return
	draw_line(Vector2(left, y), Vector2(right, y), GREY, 16.0, true)
	draw_circle(Vector2(left, y), 8.0, GREY, true, -1.0, true)
	draw_circle(Vector2(right, y), 8.0, GREY, true, -1.0, true)
	var filled_to := lerpf(left, right, fraction())
	if filled_to > left:
		draw_line(Vector2(left, y), Vector2(filled_to, y), UiKit.COLOR_PRIMARY, 16.0, true)
		draw_circle(Vector2(left, y), 8.0, UiKit.COLOR_PRIMARY, true, -1.0, true)
		draw_circle(Vector2(filled_to, y), 8.0, UiKit.COLOR_PRIMARY, true, -1.0, true)
	var font := UiKit.font()
	if font == null:
		font = ThemeDB.fallback_font
	var current := current_stage()
	for i in NAMES.size():
		var x := lerpf(left, right, float(i) / float(NAMES.size() - 1))
		var reached := total >= threshold(i)
		var c := Vector2(x, y)
		draw_circle(c, 24.0, GOLD if reached else GREY, true, -1.0, true)
		draw_arc(c, 24.0, 0.0, TAU, 28, UiKit.COLOR_PRIMARY if reached else Color("#C9C0AE"), 4.0, true)
		if reached:
			Glyphs.draw(self, "star", c, 26.0, Color.WHITE)
		var name_color: Color = UiKit.COLOR_TEXT if i == current else Color("#8A8497")
		var text_size := font.get_string_size(NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, -1, 22)
		draw_string(font, Vector2(x - text_size.x / 2.0, y + 56.0), NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, -1, 22, name_color)
