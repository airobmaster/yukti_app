extends ScreenBase
## "My Journal": a picture sticker book of the five games. Each game has a card
## with its picture, its name and up to three stars (1 finished, 2 asked Yukti
## why, 3 tried it for real). Games not played yet are greyed out; tapping any
## card opens that game, so the journal is also a way to play again. A path at
## the top (StageBar) shows how far it is to the next stage.
## There are no numbers and no scores to compare: only pictures and stars, and
## nothing leaves the device.

## The picture shown for each game (a topic picture from Glyphs).
const PICTURES := {
	"wash_hands": "handwashing",
	"brush_teeth": "teeth",
	"eat_vegetables": "fruit_vegetables",
	"sort_waste": "recycling",
	"clean_room": "tidy",
}

var stage_bar: StageBar
var cards: Dictionary = {}        # activity id -> Button
var card_stars: Dictionary = {}   # activity id -> ProgressDots
var _bubble: SpeechBubble
var _slot: CharacterSlot
var _message: String = ""
var _message_id: String = ""


class DiscPicture extends Control:
	var topic: String = ""

	func _init(topic_id: String) -> void:
		topic = topic_id
		custom_minimum_size = Vector2(92, 92)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, size.x / 2.0, Color("#F1ECFA"), true, -1.0, true)
		Glyphs.draw(self, "topic:" + topic, c, size.x * 0.7, Color.WHITE)


func _build() -> void:
	var activities: Array = []
	for activity in ContentStore.activities:
		if WhyUnlocks.is_playable(activity):
			activities.append(activity)
	add_header("My Journal")

	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 28)
	body.add_child(main)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 14)
	main.add_child(left)

	# How far the child is toward the next stage (instead of a long row of stars;
	# each game card keeps its own three stars).
	var possible := activities.size() * SaveStore.MAX_STARS_PER_ACTIVITY
	stage_bar = StageBar.new()
	stage_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_bar.set_progress(SaveStore.total_stars(), possible)
	left.add_child(stage_bar)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(grid)
	for activity in activities:
		grid.add_child(_make_card(activity))

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(340, 0)
	right.add_theme_constant_override("separation", 8)
	main.add_child(right)
	_choose_message(activities)
	_bubble = SpeechBubble.new(_message, 320.0, SpeechBubble.Tail.DOWN_LEFT)
	_bubble.font_size = 28
	_bubble.set_tappable(true)  # tap to hear it again
	_bubble.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	right.add_child(_bubble)
	_slot = CharacterSlot.new()
	_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot.custom_minimum_size = Vector2(0, 140)
	_slot.character.show_mood("cheering" if SaveStore.total_stars() > 0 else "greeting")
	right.add_child(_slot)
	_slot.tapped.connect(_say_message)

	var timer := Timer.new()  # greet shortly after arriving
	timer.one_shot = true
	timer.timeout.connect(_say_message)
	add_child(timer)
	timer.start(0.6)


func _make_card(activity: Dictionary) -> Button:
	var id := str(activity.id)
	var played := SaveStore.is_completed(id)
	var card := Button.new()
	card.custom_minimum_size = Vector2(0, 128)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_ALL
	card.accessibility_name = str(activity.title)
	card.add_theme_stylebox_override("normal", _box(Color.WHITE if played else Color("#EEEAE0"), UiKit.COLOR_PRIMARY if played else Color("#C9C0AE"), 4))
	card.add_theme_stylebox_override("hover", _box(Color("#F1ECFA"), UiKit.COLOR_PRIMARY, 4))
	card.add_theme_stylebox_override("pressed", _box(Color("#E2D9F4"), UiKit.COLOR_PRIMARY, 4))
	var inner := HBoxContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 14)
	inner.modulate = Color.WHITE if played else Color(1, 1, 1, 0.5)  # not played yet: faded
	card.add_child(inner)
	inner.offset_left = 14.0
	inner.offset_right = -14.0
	inner.add_child(_picture(id))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(text)
	var title := Label.new()
	title.text = str(activity.title)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UiKit.COLOR_TEXT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(title)
	var stars := ProgressDots.new(SaveStore.MAX_STARS_PER_ACTIVITY, "star")
	stars.set_filled(SaveStore.stars_for(id))
	text.add_child(stars)
	# Hover or first tap says the game's name; the next tap opens it.
	ListenGate.attach(card, str(activity.title), NarrationScript.activity_id(id, "title"), _open.bind(id), true)
	cards[id] = card
	card_stars[id] = stars
	return card


## A round picture for the game, drawn in the margin of the card.
func _picture(activity_id: String) -> Control:
	var wrap := CenterContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(DiscPicture.new(str(PICTURES.get(activity_id, ""))))
	return wrap


func _box(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(26)
	box.set_content_margin_all(10)
	return box


func _open(activity_id: String) -> void:
	SceneNav.go("activity", {"activity_id": activity_id})


## What Yukti says, depending on how much the child has done.
func _choose_message(activities: Array) -> void:
	var possible := activities.size() * SaveStore.MAX_STARS_PER_ACTIVITY
	var total := SaveStore.total_stars()
	var key := "journal_empty"
	if possible > 0 and total >= possible:
		key = "journal_all"
	elif total > 0:
		key = "journal_some"
	_message_id = key
	_message = ContentStore.line(key)


func _say_message() -> void:
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null and _message != "":
		narrator.speak(_message, NarrationScript.line_id(_message_id))
