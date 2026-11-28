extends SceneTree
## Exports everything Yukti says aloud as a recording script, and tracks
## recorded clips against the text they were recorded from.
##
##   godot --headless --path . -s tools/recording_script.gd
##       writes docs/audio/recording_script.csv (id, kind, status, words, text, clip file, text hash)
##   godot --headless --path . -s tools/recording_script.gd -- --check
##       lists lines with no recording, and recordings whose text has since changed
##   godot --headless --path . -s tools/recording_script.gd -- --register <id> <file.ogg>
##       records that <file> (already copied into assets/audio/narration/) is the recording of <id>
##       as the text reads now; the game plays it only while the text stays the same
##
## Until recordings exist, the game uses the device's text-to-speech voice.

const CSV_OUT := "res://docs/audio/recording_script.csv"
const MANIFEST := "res://assets/audio/narration/manifest.json"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 3 and args[0] == "--register":
		quit(_register(args[1], args[2]))
		return
	var items := NarrationScript.collect()
	if args.size() >= 1 and args[0] == "--check":
		quit(_check(items))
		return
	quit(_export(items))


func _export(items: Array) -> int:
	var manifest := _read_manifest()
	var lines := PackedStringArray(["id,kind,status,words,text,clip_file,text_hash,recorded"])
	var total_words := 0
	for item in items:
		var hash_value := NarrationScript.text_hash(item.text)
		var clip: Dictionary = manifest.get(item.id, {})
		var recorded := "yes" if str(clip.get("text_hash", "")) == hash_value else ("STALE" if not clip.is_empty() else "no")
		lines.append(",".join([_q(item.id), _q(item.kind), _q(item.status), str(item.words), _q(item.text), _q(item.id + ".ogg"), _q(hash_value.substr(0, 12)), recorded]))
		total_words += int(item.words)
	var path := ProjectSettings.globalize_path(CSV_OUT)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		printerr("Cannot write ", path)
		return 1
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("Wrote %d lines (%d words) to %s" % [items.size(), total_words, CSV_OUT])
	return 0


func _check(items: Array) -> int:
	var manifest := _read_manifest()
	var missing := 0
	var stale := 0
	var drafts := 0
	for item in items:
		var clip: Dictionary = manifest.get(item.id, {})
		if clip.is_empty():
			missing += 1
		elif str(clip.get("text_hash", "")) != NarrationScript.text_hash(item.text):
			stale += 1
			print("STALE (re-record): %s  \"%s\"" % [item.id, item.text])
		if item.status != "approved":
			drafts += 1
	print("%d lines: %d with no recording yet (text-to-speech is used), %d recordings out of date; %d lines are not approved yet." % [items.size(), missing, stale, drafts])
	print("Do not record lines that are still drafts: the wording may change.")
	return 1 if stale > 0 else 0


func _register(id: String, file_name: String) -> int:
	var known := false
	var text := ""
	for item in NarrationScript.collect():
		if item.id == id:
			known = true
			text = item.text
	if not known:
		printerr("Unknown line id: ", id)
		return 1
	if not FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/audio/narration/" + file_name)):
		printerr("Copy the file into assets/audio/narration/ first: ", file_name)
		return 1
	var data := {"clips": _read_manifest()}
	data.clips[id] = {"file": file_name, "text_hash": NarrationScript.text_hash(text)}
	var file := FileAccess.open(ProjectSettings.globalize_path(MANIFEST), FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t", false) + "\n")
	file.close()
	print("Registered ", id, " -> ", file_name)
	return 0


func _read_manifest() -> Dictionary:
	var path := ProjectSettings.globalize_path(MANIFEST)
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and typeof(json.data) == TYPE_DICTIONARY:
		var clips: Variant = (json.data as Dictionary).get("clips", {})
		if typeof(clips) == TYPE_DICTIONARY:
			return clips
	return {}


## CSV-quote a field.
func _q(text: String) -> String:
	return "\"%s\"" % text.replace("\"", "\"\"")
