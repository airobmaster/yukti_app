extends Node
## Local progress and settings (progress layer). Stores only which activities
## are done, how many stars each earned, and the grown-ups' "reduce motion"
## choice. No names, no ids of the child, no timestamps.

const SAVE_VERSION := 1
const MAX_STARS_PER_ACTIVITY := 3

## Overridable so tests never touch the real save.
var save_path: String = "user://progress.json"
## Non-empty if the last load had to discard a damaged file (for debugging only).
var last_load_problem: String = ""

## Grown-ups' setting: stops blinking, waving, bouncing and other movement.
var reduced_motion: bool = false
## Grown-ups' setting: Yukti reads her words aloud. On by default, because most
## children aged 4-6 cannot read yet; a grown-up can turn it off for readers.
var read_aloud: bool = true
## Grown-ups' choice of voice (a name such as "Microsoft Zira"; "" = pick the best
## one automatically) and its pitch (1 = normal). No device has a child voice,
## so a higher pitch is used to sound young. Stored by name, not id: ids differ per device.
var voice_name: String = ""
var voice_pitch: float = 1.5

var _completed: Dictionary = {}  # activity_id (String) -> stars (int)


func _ready() -> void:
	load_progress()


func load_progress() -> void:
	_completed = {}
	reduced_motion = false
	read_aloud = true
	voice_name = ""
	voice_pitch = 1.5
	last_load_problem = ""
	# If a previous save was interrupted after writing the temp file, recover it.
	if not FileAccess.file_exists(save_path) and FileAccess.file_exists(save_path + ".tmp"):
		DirAccess.rename_absolute(save_path + ".tmp", save_path)
	if not FileAccess.file_exists(save_path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK \
			or typeof(json.data) != TYPE_DICTIONARY:
		_quarantine("file is not valid JSON")
		return
	var completed: Variant = (json.data as Dictionary).get("completed", {})
	if typeof(completed) != TYPE_DICTIONARY:
		_quarantine("'completed' is not a dictionary")
		return
	for id in completed:
		var stars: Variant = completed[id]
		if typeof(id) == TYPE_STRING and (typeof(stars) == TYPE_INT or typeof(stars) == TYPE_FLOAT):
			_completed[id] = clampi(int(stars), 0, MAX_STARS_PER_ACTIVITY)
	# Older saves have no settings; a malformed value is ignored.
	var settings: Variant = (json.data as Dictionary).get("settings", {})
	if typeof(settings) == TYPE_DICTIONARY and typeof(settings.get("reduced_motion")) == TYPE_BOOL:
		reduced_motion = settings["reduced_motion"]
	if typeof(settings) == TYPE_DICTIONARY and typeof(settings.get("read_aloud")) == TYPE_BOOL:
		read_aloud = settings["read_aloud"]
	if typeof(settings) == TYPE_DICTIONARY and typeof(settings.get("voice_name")) == TYPE_STRING:
		voice_name = settings["voice_name"]
	if typeof(settings) == TYPE_DICTIONARY and (typeof(settings.get("voice_pitch")) == TYPE_FLOAT or typeof(settings.get("voice_pitch")) == TYPE_INT):
		voice_pitch = clampf(float(settings["voice_pitch"]), 0.5, 2.0)


func is_completed(activity_id: String) -> bool:
	return _completed.has(activity_id)


func stars_for(activity_id: String) -> int:
	return _completed.get(activity_id, 0)


func total_stars() -> int:
	var total := 0
	for id in _completed:
		total += _completed[id]
	return total


func completed_ids() -> Array:
	return _completed.keys()


## Records completion. Keeps the best star count; never lowers it.
## Returns false if the file could not be written.
func complete_activity(activity_id: String, stars: int = 1) -> bool:
	stars = clampi(stars, 0, MAX_STARS_PER_ACTIVITY)
	_completed[activity_id] = maxi(stars, _completed.get(activity_id, 0))
	return save()


## Returns false if the file could not be written (the choice still applies for this session).
func set_reduced_motion(on: bool) -> bool:
	reduced_motion = on
	return save()


func set_read_aloud(on: bool) -> bool:
	read_aloud = on
	return save()


func reset_all() -> void:
	_completed = {}
	save()


func save() -> bool:
	var tmp := save_path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("SaveStore: cannot write %s" % tmp)
		return false
	file.store_string(JSON.stringify({
		"version": SAVE_VERSION,
		"completed": _completed,
		"settings": {"reduced_motion": reduced_motion, "read_aloud": read_aloud, "voice_name": voice_name, "voice_pitch": voice_pitch},
	}))
	file.close()
	# rename overwrites on Android/Linux; Windows may refuse, so retry after remove.
	if DirAccess.rename_absolute(tmp, save_path) != OK:
		DirAccess.remove_absolute(save_path)
		if DirAccess.rename_absolute(tmp, save_path) != OK:
			push_error("SaveStore: cannot replace %s" % save_path)
			return false
	return true


func _quarantine(reason: String) -> void:
	last_load_problem = reason
	push_warning("SaveStore: discarding damaged save (%s)" % reason)
	var backup := save_path + ".corrupt"
	DirAccess.remove_absolute(backup)
	DirAccess.rename_absolute(save_path, backup)
	_completed = {}


func set_voice_name(voice: String) -> bool:
	voice_name = voice
	return save()


func set_voice_pitch(pitch: float) -> bool:
	voice_pitch = clampf(pitch, 0.5, 2.0)
	return save()
