class_name ContentLoader
extends RefCounted
## Pure, stateless content reading + review-gate rules (knowledge layer).
## Used by the ContentStore autoload and by tools/ scripts, so it must not
## depend on any autoload.

const STATUSES := ["draft", "in_review", "needs_changes", "approved", "retired"]
const SENSITIVITIES := ["general", "health", "safety"]

## Fields that count as "the reviewed content". If any of them change after
## approval, the approval no longer applies (see content_hash).
const REVIEWED_KEYS := [
	"question", "alt_phrasings", "answers", "grown_ups_note", "applies_to",
	"title", "instructions", "learning_objective", "text",
	"steps", "bins", "colours", "items", "ask_first", "finish_line", "try_it_line", "grown_ups_text",
]


## Reads a JSON collection file shaped like {"schema_version": N, "<key>": [ ... ]}.
## Returns {"items": Array, "errors": Array}. Never throws.
static func load_items(path: String, key: String, required_fields: Array) -> Dictionary:
	var result := {"items": [], "errors": []}
	if not FileAccess.file_exists(path):
		result.errors.append("%s: file not found" % path)
		return result
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		result.errors.append("%s: invalid JSON (line %d: %s)" % [path, json.get_error_line(), json.get_error_message()])
		return result
	if typeof(json.data) != TYPE_DICTIONARY or typeof(json.data.get(key)) != TYPE_ARRAY:
		result.errors.append("%s: expected an object with a '%s' array" % [path, key])
		return result
	var seen := {}
	for raw in json.data[key]:
		if typeof(raw) != TYPE_DICTIONARY:
			result.errors.append("%s: entry is not an object" % path)
			continue
		var item: Dictionary = raw
		var id := str(item.get("id", ""))
		var missing := []
		for field in required_fields:
			if not item.has(field) or (typeof(item[field]) == TYPE_STRING and String(item[field]).strip_edges() == ""):
				missing.append(field)
		if id == "" or not missing.is_empty():
			result.errors.append("%s: entry '%s' missing %s" % [path, id, missing])
			continue
		if seen.has(id):
			result.errors.append("%s: duplicate id '%s'" % [path, id])
			continue
		seen[id] = true
		result.items.append(item)
	return result


## A fingerprint of everything a reviewer approved. Editing the wording of an
## approved item changes this, which voids the approval until re-reviewed.
static func content_hash(item: Dictionary) -> String:
	var payload := {}
	for key in REVIEWED_KEYS:
		if item.has(key):
			payload[key] = item[key]
	var review: Variant = item.get("review")
	if typeof(review) == TYPE_DICTIONARY and review.has("sources"):
		payload["sources"] = review["sources"]
	return JSON.stringify(payload, "", true).sha256_text()


## True if `records` holds a complete approval for `role`.
static func has_approval(records: Variant, role: String) -> bool:
	if typeof(records) != TYPE_ARRAY:
		return false
	for record in records:
		if typeof(record) == TYPE_DICTIONARY and str(record.get("role", "")) == role \
				and str(record.get("decision", "")) == "approved" \
				and str(record.get("reviewer", "")).strip_edges() != "" \
				and str(record.get("date", "")).strip_edges() != "":
			return true
	return false


## Lists everything wrong with an item's review record. Empty array = fine.
static func review_problems(item: Dictionary) -> Array:
	var problems := []
	var review: Variant = item.get("review")
	if typeof(review) != TYPE_DICTIONARY:
		return ["no review block"]
	var status := str(review.get("status", ""))
	if not STATUSES.has(status):
		problems.append("unknown status '%s'" % status)
	var sensitivity := str(item.get("sensitivity", "general"))
	if not SENSITIVITIES.has(sensitivity):
		problems.append("unknown sensitivity '%s'" % sensitivity)
	if status != "approved":
		return problems
	var roles: Variant = review.get("required_roles", [])
	if typeof(roles) == TYPE_ARRAY and not roles.is_empty():
		# Several reviewers (for example dental, dietitian): every role must have signed off.
		for role in roles:
			if not has_approval(review.get("records"), str(role)):
				problems.append("approved but no complete approval from '%s'" % role)
	else:
		if str(review.get("reviewer", "")).strip_edges() == "":
			problems.append("approved without reviewer")
		if str(review.get("review_date", "")).strip_edges() == "":
			problems.append("approved without review_date")
	if int(review.get("version", 0)) < 1:
		problems.append("approved without version")
	if sensitivity != "general" and (typeof(review.get("sources")) != TYPE_ARRAY or review.sources.is_empty()):
		problems.append("%s content approved without sources" % sensitivity)
	if str(review.get("reviewed_hash", "")) == "":
		problems.append("approved without reviewed_hash")
	elif str(review.get("reviewed_hash")) != content_hash(item):
		problems.append("content changed since it was reviewed")
	return problems


## Problems that depend on today's date (kept apart so the game itself never
## hides content just because a date passed; used by the release checks).
static func due_problems(item: Dictionary, today: String) -> Array:
	var review: Variant = item.get("review")
	if typeof(review) == TYPE_DICTIONARY:
		var due := str(review.get("next_review_date", ""))
		if due != "" and due < today:
			return ["review overdue (was due %s)" % due]
	return []


static func status_of(item: Dictionary) -> String:
	var review: Variant = item.get("review")
	return str(review.get("status", "")) if typeof(review) == TYPE_DICTIONARY else ""


## An item with no "applies_to" applies everywhere.
static func applies_to_region(item: Dictionary, region: String) -> bool:
	var regions: Variant = item.get("applies_to")
	if typeof(regions) != TYPE_ARRAY or regions.is_empty():
		return true
	return regions.has(region)


## Release builds: only complete, approved items. Development builds
## (include_drafts) additionally show anything not retired, so you can play
## through work in progress.
static func is_publishable(item: Dictionary, include_drafts: bool) -> bool:
	var status := status_of(item)
	if status == "approved" and review_problems(item).is_empty():
		return true
	return include_drafts and status != "retired" and STATUSES.has(status)


## Checks that ids mentioned in one file exist in another.
static func cross_problems(questions: Array, sources: Array, activities: Array) -> Array:
	var problems := []
	var question_ids := {}
	var source_ids := {}
	for q in questions:
		question_ids[q.id] = true
	for s in sources:
		source_ids[s.id] = true
	for q in questions:
		var review: Variant = q.get("review")
		if typeof(review) == TYPE_DICTIONARY:
			for source_id in review.get("sources", []):
				if not source_ids.has(source_id):
					problems.append("%s cites unknown source '%s'" % [q.id, source_id])
		for related_id in q.get("related", []):
			if not question_ids.has(related_id):
				problems.append("%s lists unknown related question '%s'" % [q.id, related_id])
		var base := str(q.get("variant_of", ""))
		if base != "" and not question_ids.has(base):
			problems.append("%s is a variant of unknown question '%s'" % [q.id, base])
	for a in activities:
		for linked_id in a.get("linked_questions", []):
			if not question_ids.has(linked_id):
				problems.append("activity %s links to unknown question '%s'" % [a.id, linked_id])
	return problems
