extends Node
## Reads Yukti's words aloud, so children who cannot read yet can play.
##
## Today it uses a text-to-speech voice on the device: Heera if installed (the
## project's chosen voice), otherwise a female English voice
## if there is one (British first, then American, then Indian English), spoken
## at a raised pitch so it sounds young. No device ships a real child voice, so
## a grown-up can change the voice and the pitch in the For grown-ups area.
## If a recording exists for a line it plays that instead, so a human (child)
## voice can be added later with no change to the game: drop the .ogg files in
## assets/audio/narration/ and list them in manifest.json (see
## docs/audio/RECORDING.md). A recording is only used while the text it was
## recorded from is unchanged.
##
## Read aloud is on by default and a grown-up can switch it off (children who
## read can play quietly). Text always stays on screen as well.

signal finished  # the queued lines have all been spoken

const RATE := 0.9      # a little slower than adult speech
const VOLUME := 90
const DEFAULT_PITCH := 1.5
const CLIPS_DIR := "res://assets/audio/narration/"
const SAMPLE_TEXT := "Hello! I'm Yukti. Let's play!"

const PITCH_LEVELS := [
	{"label": "Normal", "value": 1.0},
	{"label": "Higher", "value": 1.25},
	{"label": "Child-like", "value": 1.5},
	{"label": "Very high", "value": 1.8},
]

## Voices Yukti should use whenever the device has them, in this order (matched
## on the voice name). Heera is a female Indian-English voice.
const PREFERRED_VOICES := ["heera"]

## Voices are not labelled male/female by the system, so go by first name.
const FEMALE_HINTS := [
	"zira", "hazel", "susan", "heera", "samantha", "karen", "moira", "tessa", "fiona", "serena",
	"victoria", "female", "libby", "sonia", "kate", "amy", "emma", "joanna", "salli", "kendra",
	"kimberly", "ivy", "nicole", "raveena", "aditi", "catherine", "linda", "jenny", "aria", "mia",
]
const MALE_HINTS := [
	"david", "mark", "ravi", "george", "james", "daniel", "richard", "brian", "matthew", "russell",
	"male", "guy", "ryan", "thomas", "oliver", "arthur", "alex", "fred", "tom", "rishi",
]

## The voice in use ("" = none, so the game stays silent).
var voice_id: String = ""
var voice_name: String = ""
## Tests set this to capture what would be spoken instead of using the device.
var speak_hook: Callable = Callable()

var _voices: Array = []  # English voices, best first: [{name, id, language}]
var _manifest: Dictionary = {}  # clip id -> {file, text_hash}
var _player: AudioStreamPlayer
var _queue: Array = []
var _last: Array = []
var _speaking: bool = false
var _utterance: int = 0
var _current_utterance: int = -1
var _current_item: Dictionary = {}
var _retried: bool = false
var _first_of_list: bool = true
var _current_is_hover: bool = false  # the line being said is only a hover read (may be cut short)
var _pending_hover: Dictionary = {}   # the latest hover that had to wait for Yukti to finish
var _last_heard_id: String = ""


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_player.finished.connect(_on_clip_finished)
	_load_manifest()
	refresh_voice()
	if _device_can_speak():
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, _on_utterance_done)
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, _on_utterance_canceled)


# ------------------------------------------------------------------- settings

## Read aloud setting (on by default).
func is_enabled() -> bool:
	var store := get_node_or_null("/root/SaveStore")
	return store == null or bool(store.get("read_aloud"))


## Pitch for the voice (1 = normal); a grown-up can change it.
func pitch() -> float:
	var store := get_node_or_null("/root/SaveStore")
	if store != null:
		return clampf(float(store.get("voice_pitch")), 0.5, 2.0)
	return DEFAULT_PITCH


func pitch_label() -> String:
	var current := pitch()
	var best: Dictionary = PITCH_LEVELS[0]
	for level in PITCH_LEVELS:
		if absf(float(level.value) - current) < absf(float(best.value) - current):
			best = level
	return str(best.label)


## Can anything actually be spoken on this device right now?
func is_available() -> bool:
	return voice_id != "" or not _manifest.is_empty() or speak_hook.is_valid()


## Id of the line most recently asked for ("" if none): lets a screen avoid
## repeating a line the child has just heard.
func last_id() -> String:
	return _last_heard_id



func is_speaking() -> bool:
	return _speaking or not _queue.is_empty()


func voice_count() -> int:
	return _voices.size()


## Pick the voice again (after the grown-up's choice changes). A saved voice
## name wins if this device has it; otherwise the best-ranked voice.
func refresh_voice() -> void:
	_voices = []
	voice_id = ""
	voice_name = ""
	if not _device_can_speak():
		return
	_voices = rank_voices(DisplayServer.tts_get_voices())
	var store := get_node_or_null("/root/SaveStore")
	var chosen := choose_voice(_voices, str(store.get("voice_name")) if store != null else "")
	voice_id = str(chosen.get("id", ""))
	voice_name = str(chosen.get("name", ""))


## Next voice on this device, saved as the grown-up's choice. Speaks a sample.
func cycle_voice() -> String:
	if _voices.size() < 2:
		return voice_name
	var index := 0
	for i in _voices.size():
		if str(_voices[i].id) == voice_id:
			index = i
	var next: Dictionary = _voices[(index + 1) % _voices.size()]
	var store := get_node_or_null("/root/SaveStore")
	if store != null:
		store.set_voice_name(str(next.name))
	voice_id = str(next.id)
	voice_name = str(next.name)
	speak(SAMPLE_TEXT, "")
	return voice_name


## Next pitch level, saved. Speaks a sample.
func cycle_pitch() -> String:
	var current := pitch()
	var index := 0
	for i in PITCH_LEVELS.size():
		if absf(float(PITCH_LEVELS[i].value) - current) < 0.01:
			index = i
	var next: Dictionary = PITCH_LEVELS[(index + 1) % PITCH_LEVELS.size()]
	var store := get_node_or_null("/root/SaveStore")
	if store != null:
		store.set_voice_pitch(float(next.value))
	speak(SAMPLE_TEXT, "")
	return str(next.label)


# ------------------------------------------------------------- voice choosing

## English voices only, best first: female before male, then British, American,
## Indian English, other English.
static func rank_voices(all_voices: Array) -> Array:
	var scored: Array = []
	for voice in all_voices:
		var language := str(voice.get("language", "")).replace("_", "-").to_lower()
		var score := 0
		if language.begins_with("en-gb"):
			score = 5
		elif language.begins_with("en-us"):
			score = 4
		elif language.begins_with("en-in"):
			score = 3
		elif language.begins_with("en-"):
			score = 2
		elif language == "en":
			score = 1
		else:
			continue
		var first_name := str(voice.get("name", "")).to_lower()
		for preferred in PREFERRED_VOICES:
			if first_name.contains(preferred):
				score += 100  # the project's chosen voice wins when it is installed
				break
		for hint in FEMALE_HINTS:
			if first_name.contains(hint):
				score += 10
				break
		for hint in MALE_HINTS:
			if first_name.contains(hint):
				score -= 10
				break
		scored.append({"score": score, "voice": voice})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	var ranked: Array = []
	for entry in scored:
		ranked.append(entry.voice)
	return ranked


static func choose_voice(ranked: Array, preferred_name: String) -> Dictionary:
	if preferred_name != "":
		for voice in ranked:
			if str(voice.get("name", "")) == preferred_name:
				return voice
	return ranked[0] if not ranked.is_empty() else {}


# --------------------------------------------------------------------- speaking

## Speak one line. `id` comes from NarrationScript; it finds a recording if one exists.
func speak(text: String, id: String = "") -> void:
	speak_all([{"text": text, "id": id}])


## Speak several lines one after another, replacing anything being said.
## `hover` marks a passive read (a pointer resting on a choice): it is not
## remembered for replay and may be cut short by the next hover.
func speak_all(items: Array, hover: bool = false) -> void:
	_clear()  # does not stop the device itself: the first new line interrupts it
	if not hover:
		_last = items.duplicate(true)
		_pending_hover = {}  # a hover that was waiting is out of date now
	_current_is_hover = hover
	if not is_enabled() or items.is_empty():
		_stop_device()
		return
	_queue = items.duplicate(true)
	_first_of_list = true
	_next()


## A pointer is resting on a choice. If Yukti is in the middle of saying
## something of her own (a question, an explanation) this must not cut her
## off: remember it (the latest one wins) and read it when she has finished,
## but only if `still_valid` says the pointer is still on that choice. If she
## is only reading another hover, this replaces it at once.
func speak_hover(text: String, id: String = "", still_valid: Callable = Callable()) -> void:
	if not is_enabled():
		return
	var item := {"text": text, "id": id}
	if is_speaking() and not _current_is_hover:
		_pending_hover = {"item": item, "valid": still_valid}
		return
	_pending_hover = {}
	speak_all([item], true)


## Say the last thing again (tapping Yukti or her speech bubble).
func replay() -> void:
	if not _last.is_empty():
		speak_all(_last)


func stop() -> void:
	_pending_hover = {}
	_clear()
	_stop_device()


# ------------------------------------------------------------------ internals

func _clear() -> void:
	_queue.clear()
	_current_is_hover = false
	_speaking = false
	_current_utterance = -1
	_current_item = {}
	if _player != null:
		_player.stop()


func _stop_device() -> void:
	if _device_can_speak():
		DisplayServer.tts_stop()


func _next() -> void:
	if _queue.is_empty():
		_speaking = false
		_current_item = {}
		finished.emit()
		_play_pending_hover()
		return
	var item: Dictionary = _queue.pop_front()
	_retried = false
	_speak_item(item)


## Yukti has finished: read the choice the pointer is on NOW (the latest
## hover), not one it passed over earlier, and nothing if it has moved away.
func _play_pending_hover() -> void:
	if _pending_hover.is_empty():
		return
	var pending := _pending_hover
	_pending_hover = {}
	var valid: Callable = pending.get("valid", Callable())
	if valid.is_valid() and not bool(valid.call()):
		return
	speak_all([pending.item], true)


func _speak_item(item: Dictionary) -> void:
	var text := str(item.get("text", ""))
	var id := str(item.get("id", ""))
	if text.strip_edges() == "":
		_next()
		return
	_current_item = item
	_last_heard_id = id
	var interrupt := _first_of_list
	_first_of_list = false
	if speak_hook.is_valid():
		_speaking = true
		_utterance += 1
		_current_utterance = _utterance
		speak_hook.call(text, id)
		return
	var clip := _clip_for(id, text)
	if clip != null:
		_stop_device()
		_speaking = true
		_player.stream = clip
		_player.play()
		return
	if voice_id != "":
		_speaking = true
		_utterance += 1
		_current_utterance = _utterance
		# interrupt=true replaces whatever is being said in one step, which
		# avoids a stop-then-speak race that could swallow the new line.
		DisplayServer.tts_speak(text, voice_id, VOLUME, pitch(), RATE, _utterance, interrupt)
		return
	_next()  # nothing can say this line; carry on silently (the text is on screen)


func _on_utterance_done(utterance_id: int) -> void:
	if utterance_id == _current_utterance:
		_current_utterance = -1
		_next()


## The engine cancelled a line we did not ask it to stop (our own stops clear
## the current id first). Say it once more rather than silently losing it.
func _on_utterance_canceled(utterance_id: int) -> void:
	if utterance_id != _current_utterance or _current_item.is_empty():
		return
	if _retried:
		_current_utterance = -1
		_next()  # it failed twice; move on, the text is on screen
		return
	_retried = true
	var item := _current_item
	_first_of_list = true
	_speak_item(item)


func _on_clip_finished() -> void:
	_next()


func _clip_for(id: String, text: String) -> AudioStream:
	var entry: Variant = _manifest.get(id)
	if id == "" or typeof(entry) != TYPE_DICTIONARY:
		return null
	if str(entry.get("text_hash", "")) != NarrationScript.text_hash(text):
		return null  # the wording changed since it was recorded
	var path := CLIPS_DIR + str(entry.get("file", ""))
	if not ResourceLoader.exists(path):
		return null
	return load(path) as AudioStream


func _load_manifest() -> void:
	var path := CLIPS_DIR + "manifest.json"
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and typeof(json.data) == TYPE_DICTIONARY:
		var clips: Variant = (json.data as Dictionary).get("clips", {})
		if typeof(clips) == TYPE_DICTIONARY:
			_manifest = clips


func _device_can_speak() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)
