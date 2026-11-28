extends Node
## Screen navigation. The only place that knows scene file paths.
## Also handles the Android system Back button.

const SCREENS := {
	"title": "res://scenes/title.tscn",
	"home": "res://scenes/home.tscn",
	"activity": "res://scenes/activity.tscn",
	"journal": "res://scenes/journal.tscn",
	"parent": "res://scenes/parent.tscn",
	"gallery": "res://scenes/gallery.tscn",
	"why": "res://scenes/why.tscn",
}

## Where Back goes from each screen. "title" has no entry: Back there quits.
const BACK_TARGET := {
	"home": "title",
	"activity": "home",
	"journal": "home",
	"why": "home",
	"parent": "title",
	"gallery": "title",
}

var current: String = "title"
## Data handed to the next screen, e.g. {"activity_id": "wash_hands"}.
var params: Dictionary = {}


func go(screen: String, new_params: Dictionary = {}) -> void:
	if not SCREENS.has(screen):
		push_error("SceneNav: unknown screen '%s'" % screen)
		return
	params = new_params
	current = screen
	var narrator := get_node_or_null("/root/Narrator")
	if narrator != null:
		narrator.stop()  # nothing from the old screen keeps talking
	var err := get_tree().change_scene_to_file(SCREENS[screen])
	if err != OK:
		push_error("SceneNav: could not load '%s' (error %d)" % [screen, err])


func go_back() -> void:
	if BACK_TARGET.has(current):
		go(BACK_TARGET[current])
	else:
		get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
