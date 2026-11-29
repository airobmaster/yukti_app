class_name EndPanel
extends HBoxContainer
## The row shown when a game is finished: the stars earned, "Ask Yukti Why?"
## (only if the game has questions), "Play again" and "All done". Shared by
## every game so they all end the same way.

signal replay_pressed

var stars: ProgressDots


func _init(activity_id: String, offer_why: bool) -> void:
	add_theme_constant_override("separation", 16)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stars = ProgressDots.new(3, "star")
	var store := Engine.get_main_loop() as SceneTree
	var earned := 1
	if store != null:
		earned = maxi(int(store.root.get_node("SaveStore").call("stars_for", activity_id)), 1)
	stars.set_filled(earned)
	add_child(stars)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(spacer)
	if offer_why:
		add_child(_button("Ask Yukti Why?", "speech", "ask_why", 330.0, func() -> void:
			(Engine.get_main_loop() as SceneTree).root.get_node("SceneNav").call("go", "why", {"activity_id": activity_id})))
	add_child(_button("Play again", "replay", "play_again", 230.0, func() -> void: replay_pressed.emit()))
	add_child(_button("All done", "tick", "all_done", 200.0, func() -> void:
		(Engine.get_main_loop() as SceneTree).root.get_node("SceneNav").call("go", "home")))


func _button(text: String, glyph: String, key: String, width: float, action: Callable) -> Button:
	var button := GlyphButton.new(glyph, 40.0)
	button.text = text
	button.custom_minimum_size = Vector2(width, 84)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(action)
	ListenGate.attach(button, NarrationScript.BUTTONS[key], NarrationScript.button_id(key), Callable(), false)
	return button
