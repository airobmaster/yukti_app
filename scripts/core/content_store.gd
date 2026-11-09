extends Node
## Holds the publishable content in memory. Screens ask this; they never read
## JSON files themselves.

const ACTIVITIES_PATH := "res://data/content/activities.json"
const QUESTIONS_PATH := "res://data/content/questions.json"
const SOURCES_PATH := "res://data/content/sources.json"
const REGIONS_PATH := "res://data/content/regions.json"
const PARENT_INFO_PATH := "res://data/content/parent_info.json"
const DIALOGUE_PATH := "res://data/content/dialogue.json"

## The age band being served. Other bands are added as extra entries in a
## question's "answers" list (see docs/content/KNOWLEDGE_BASE.md).
const AGE_BAND := "4-6"
const DEFAULT_REGION := "GB"

## Debug/editor builds show drafts so you can develop; release builds never do.
var include_drafts: bool = OS.is_debug_build()

## Which country's content is served ("GB" = United Kingdom, "IN" = India).
## Content tagged for other regions is hidden. There is deliberately no
## in-app switch yet: India content does not exist, so switching would empty the game.
var region: String = DEFAULT_REGION

var activities: Array = []
var questions: Array = []
var sources: Dictionary = {}  # source id -> record
var regions: Array = []
var parent_sections: Array = []
var dialogue: Dictionary = {}  # line id -> text
## Human-readable problems found while loading (for developers, not children).
var load_errors: Array = []


func _ready() -> void:
	reload()


func set_region(region_id: String) -> void:
	region = region_id
	reload()


func reload() -> void:
	load_errors = []
	activities = _load_gated(ACTIVITIES_PATH, "activities", ["id", "title", "mechanic"])
	questions = _load_gated(QUESTIONS_PATH, "questions", ["id", "question", "answers"])
	dialogue = {}
	for item in _load_gated(DIALOGUE_PATH, "lines", ["id", "text"]):
		dialogue[item.id] = str(item.text)
	sources = {}
	var source_result := ContentLoader.load_items(SOURCES_PATH, "sources", ["id", "organisation", "title", "url"])
	load_errors.append_array(source_result.errors)
	for item in source_result.items:
		sources[item.id] = item
	var region_result := ContentLoader.load_items(REGIONS_PATH, "regions", ["id", "name"])
	load_errors.append_array(region_result.errors)
	regions = region_result.items
	var parent := ContentLoader.load_items(PARENT_INFO_PATH, "sections", ["id", "heading", "body"])
	load_errors.append_array(parent.errors)
	parent_sections = parent.items
	for message in load_errors:
		push_warning("ContentStore: " + message)


## One of Yukti's lines, or "" if it is missing or not approved for this build.
func line(line_id: String) -> String:
	return str(dialogue.get(line_id, ""))


func get_activity(activity_id: String) -> Dictionary:
	for item in activities:
		if item.id == activity_id:
			return item
	return {}


func get_question(question_id: String) -> Dictionary:
	for item in questions:
		if item.id == question_id:
			return item
	return {}


## Questions linked to an activity (via the activity's "linked_questions" list),
## limited to what is published for the current region.
func questions_for_activity(activity_id: String) -> Array:
	var ids: Array = get_activity(activity_id).get("linked_questions", [])
	var found := []
	for q in questions:
		if ids.has(q.id):
			found.append(q)
	return found


## The answer for the current age band, or {} if there is none.
func answer_for(question: Dictionary) -> Dictionary:
	for answer in question.get("answers", []):
		if typeof(answer) == TYPE_DICTIONARY and str(answer.get("age_band", "")) == AGE_BAND:
			return answer
	return {}


## Source records for a question, for a future "where does this come from" view.
func sources_for(question: Dictionary) -> Array:
	var found := []
	var review: Variant = question.get("review")
	if typeof(review) == TYPE_DICTIONARY:
		for source_id in review.get("sources", []):
			if sources.has(source_id):
				found.append(sources[source_id])
	return found


func is_draft(item: Dictionary) -> bool:
	return ContentLoader.status_of(item) != "approved"


func _load_gated(path: String, key: String, required: Array) -> Array:
	var loaded := ContentLoader.load_items(path, key, required)
	load_errors.append_array(loaded.errors)
	var out := []
	for item in loaded.items:
		if ContentLoader.applies_to_region(item, region) and ContentLoader.is_publishable(item, include_drafts):
			out.append(item)
	return out
