class_name NarrationScript
extends RefCounted
## The single list of everything Yukti can say aloud, with stable ids.
## The game narrates through these ids and the recording script is exported
## from them, so a recording made later always lines up with the right text.
##
## Id scheme: line.<id> | act.<activity>.<field> | step.<activity>.<step> |
##            opt.<activity>.<step> (a choice card) | btn.<key> |
##            q.<question> | a.<question> | r.<question>
## No dependency on autoloads, so tools and tests can use it directly.

const ACTIVITY_FIELDS := ["title", "instructions", "ask_first", "finish_line", "try_it_line"]

## Button labels that are read aloud (key -> words).
const BUTTONS := {
	"play": "Play",
	"journal": "My Journal",
	"try_it": "Try it for real!",
	"play_again": "Play again",
	"all_done": "All done",
	"ask_why": "Ask Yukti Why?",
	"all_questions": "All questions",
	"previous_question": "Previous question",
	"next_question": "Next question",
	"all_games": "All games",
}


static func line_id(line: String) -> String:
	return "line.%s" % line


static func activity_id(activity: String, field: String) -> String:
	return "act.%s.%s" % [activity, field]


static func step_id(activity: String, step: String) -> String:
	return "step.%s.%s" % [activity, step]


static func item_id(activity: String, item: String) -> String:
	return "item.%s.%s" % [activity, item]


static func item_say_id(activity: String, item: String) -> String:
	return "itemsay.%s.%s" % [activity, item]


static func colour_id(activity: String, colour: String) -> String:
	return "colour.%s.%s" % [activity, colour]


static func bin_id(activity: String, bin: String) -> String:
	return "bin.%s.%s" % [activity, bin]


static func question_id(question: String) -> String:
	return "q.%s" % question


static func answer_id(question: String) -> String:
	return "a.%s" % question


static func real_life_id(question: String) -> String:
	return "r.%s" % question


## Every narrated string in the content files: [{id, kind, text, source, status}].
static func collect() -> Array:
	var items: Array = []
	var dialogue := ContentLoader.load_items("res://data/content/dialogue.json", "lines", ["id", "text"])
	for line in dialogue.items:
		items.append(_item(line_id(line.id), "Yukti line", str(line.text), "dialogue.json", line))
	var activities := ContentLoader.load_items("res://data/content/activities.json", "activities", ["id", "title", "mechanic"])
	for activity in activities.items:
		for field in ACTIVITY_FIELDS:
			if str(activity.get(field, "")).strip_edges() != "":
				items.append(_item(activity_id(activity.id, field), "Activity: " + field, str(activity[field]), "activities.json", activity))
		for step in activity.get("steps", []):
			items.append(_item(option_id(activity.id, step.id), "Choice card", option_text(step), "activities.json", activity))
			items.append(_item(step_id(activity.id, step.id), "Step instruction", str(step.get("say", "")), "activities.json", activity))
		for colour in activity.get("colours", []):
			items.append(_item(colour_id(activity.id, colour.id), "Colour prompt", str(colour.get("ask", "")), "activities.json", activity))
		for thing in activity.get("items", []):
			if activity.has("colours"):
				items.append(_item(option_id(activity.id, thing.id), "Choice card", option_text(thing), "activities.json", activity))
			else:
				items.append(_item(item_id(activity.id, thing.id), "Item to sort", str(thing.get("label", "")), "activities.json", activity))
			items.append(_item(item_say_id(activity.id, thing.id), "Item explanation", str(thing.get("say", "")), "activities.json", activity))
		for bin in activity.get("bins", []):
			items.append(_item(bin_id(activity.id, bin.id), "Bin question", str(bin.get("ask", bin.get("label", ""))), "activities.json", activity))
	var questions := ContentLoader.load_items("res://data/content/questions.json", "questions", ["id", "question", "answers"])
	for q in questions.items:
		items.append(_item(question_id(q.id), "Question", str(q.question), "questions.json", q))
		for answer in q.answers:
			if str(answer.get("age_band", "")) == "4-6":
				items.append(_item(answer_id(q.id), "Answer", str(answer.get("short_answer", "")), "questions.json", q))
				if str(answer.get("real_life", "")).strip_edges() != "":
					items.append(_item(real_life_id(q.id), "Try it for real", str(answer.real_life), "questions.json", q))
	for key in BUTTONS:
		items.append({"id": button_id(key), "kind": "Button", "text": BUTTONS[key], "source": "code", "status": "approved", "words": word_count(BUTTONS[key])})
	return items


static func word_count(text: String) -> int:
	var count := 0
	for word in text.split(" ", false):
		if word.strip_edges() != "":
			count += 1
	return count


static func text_hash(text: String) -> String:
	return text.strip_edges().sha256_text()


static func _item(id: String, kind: String, text: String, source: String, owner: Dictionary) -> Dictionary:
	return {
		"id": id, "kind": kind, "text": text, "source": source,
		"status": ContentLoader.status_of(owner), "words": word_count(text),
	}


static func button_id(key: String) -> String:
	return "btn.%s" % key


## What Yukti says when a child hovers over or first taps a choice card.
static func option_id(activity: String, step: String) -> String:
	return "opt.%s.%s" % [activity, step]


## "Is it wet hands?" Yukti asks about the choice, the way you would to a child.
## A step can supply its own wording with an "ask" field.
static func option_text(step: Dictionary) -> String:
	var custom := str(step.get("ask", "")).strip_edges()
	if custom != "":
		return custom
	var label := str(step.get("label", step.get("text", ""))).strip_edges()
	if label != "":
		label = label.substr(0, 1).to_lower() + label.substr(1)
	return "Is it %s?" % label
