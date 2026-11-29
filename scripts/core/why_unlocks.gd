class_name WhyUnlocks
extends RefCounted
## Which "Ask Yukti Why?" questions a child may see: only those linked to
## activities they have finished. Finishing Wash Your Hands opens the
## handwashing questions; finishing Brush Your Teeth adds the teeth ones.


static func _content() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("ContentStore")


static func _save() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("SaveStore")


## Activities that have at least one question (published for this build),
## in the order they appear in the content.
static func activities_with_questions() -> Array:
	var found: Array = []
	for activity in _content().activities:
		if is_playable(activity) and not _content().questions_for_activity(str(activity.id)).is_empty():
			found.append(activity)
	return found


## Only real games count. A placeholder that can be "finished" with a test
## button (no steps yet) never unlocks anything.
static func is_playable(activity: Dictionary) -> bool:
	match str(activity.get("mechanic", "")):
		"sequence":
			return not (activity.get("steps", []) as Array).is_empty()
		"classify", "choice", "drag_drop":
			return not (activity.get("items", []) as Array).is_empty()
	return false


static func is_unlocked(activity_id: String) -> bool:
	return is_playable(_content().get_activity(activity_id)) and _save().is_completed(activity_id) and not _content().questions_for_activity(activity_id).is_empty()


## Activities whose questions can be asked now.
static func unlocked_activities() -> Array:
	var found: Array = []
	for activity in activities_with_questions():
		if is_unlocked(str(activity.id)):
			found.append(activity)
	return found


## True when Ask Yukti Why? has something to offer.
static func any_unlocked() -> bool:
	return not unlocked_activities().is_empty()


## Only the questions of finished activities.
static func unlocked_questions() -> Array:
	var found: Array = []
	for activity in unlocked_activities():
		found.append_array(_content().questions_for_activity(str(activity.id)))
	return found
